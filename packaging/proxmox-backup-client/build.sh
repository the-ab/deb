#!/bin/bash
# SPDX-License-Identifier: AGPL-3.0-or-later
set -euo pipefail
test "$PWD" = /work
test -e src/proxmox-backup/Cargo.lock
test ! -e cargo/registry/src
# Original source snapshots from fetch.sh. Keep the system FUSE ABI out of this build.
(
cd src
sed -i '/Ok("aarch64") =>/a\        Ok("arm") => "arm-linux-gnueabihf",' proxmox-backup/pbs-buildcfg/build.rs
cd proxmox-backup
mv .cargo/config.toml .cargo/config.debian
sed -i -E '/^\[patch.crates-io\]/,$ s/^#([a-z0-9_-]+ *= *\{ *path *= *"\.\.\/)/\1/' Cargo.toml
if ! grep -q '^proxmox-syslog-api = { path' Cargo.toml; then
  sed -i '/^\[patch.crates-io\]/a proxmox-syslog-api = { path = "../proxmox/proxmox-syslog-api" }' Cargo.toml
fi
)
(
cd src/proxmox/proxmox-sys/src
sed -i '115s/count,/count.try_into()?,/' crypt.rs
sed -i 's/fs_type: stat.f_type,/fs_type: stat.f_type as u32 as i64,/' fs/mod.rs
sed -i -e '/^    fn timer_settime(/i\    #[link_name = "__timer_settime64"]' -e '103,112c\    let mut ts: libc::timespec = unsafe { std::mem::zeroed() };\n    if let Some(value) = v {\n        ts.tv_sec = value.as_secs() as i64;\n        ts.tv_nsec = value.subsec_nanos() as libc::c_long;\n    }\n    ts' linux/timer.rs
cd ../../../..
)
(
cd src/proxmox-backup
sed -i 's/stat\.st_mtime_nsec/stat.st_mtime_nsec as i64/g' pbs-config/src/{user,acl}.rs
# Jammy's libfuse was compiled for the 32-bit time ABI. Do not mix stat layouts.
sed -i -E '/^pbs-(fuse-loop|pxar-fuse)\.workspace/d' {pxar-bin,proxmox-backup-client}/Cargo.toml
sed -i '/^mod mount;/d;/^pub use mount::\*;/d;2289,2291d' proxmox-backup-client/src/main.rs
sed -i "s/pbs_pxar_fuse:://g;1a type Reader = Arc<dyn pxar::accessor::ReadAt + Send + Sync + 'static>;\ntype Accessor = pxar::accessor::aio::Accessor<Reader>;" proxmox-backup-client/src/helper.rs
sed -i '459,509d;601,608d' pxar-bin/src/main.rs
)
(
cd src/proxmox-backup
sed -i '258,269c\        let mut times: [libc::timespec; 2] = unsafe { std::mem::zeroed() };\n        times[0].tv_nsec = libc::UTIME_NOW;\n        times[1].tv_nsec = libc::UTIME_OMIT;' pbs-datastore/src/chunk_store.rs
sed -i '43,54c\    let mut times: [libc::timespec; 2] = unsafe { std::mem::zeroed() };\n    times[0].tv_nsec = libc::UTIME_OMIT;\n    times[1].tv_sec = mtime.secs;\n    times[1].tv_nsec = mtime.nanos as _;\n    times' pbs-client/src/pxar/metadata.rs
)
(
sed -i 's/Ok(fs_stat.f_type)/Ok(fs_stat.f_type as u32 as i64)/' src/proxmox-backup/pbs-client/src/pxar/create.rs
)
(
cd src/proxmox-backup/pbs-client/src
sed -i -e 's/AtomicU64, AtomicUsize/AtomicU64/g;s/AtomicUsize/AtomicU64/g;s/-> usize/-> u64/g;s/pub(crate) \([a-z_]*\): usize,/pub(crate) \1: u64,/g;s/\.fetch_add(chunk_len,/.fetch_add(chunk_len as u64,/g;s/ as usize//g' backup_stats.rs
sed -i -e 's/AtomicUsize/AtomicU64/g;s/fetch_add(response.size,/fetch_add(response.size as u64,/;504s/((size_dirty \* 1_000_000) \/ (upload_stats.duration.as_micros() as usize)).into()/((size_dirty as u128 * 1_000_000 \/ upload_stats.duration.as_micros().max(1)) as u64).into()/' backup_writer.rs
sed -i -e 's/pub size: usize/pub size: u64/' inject_reused_chunks.rs
sed -i -e '1228s/size.raw() as usize/size.raw()/' pxar/create.rs
)
(
sed -i '666s/to_skip as usize/to_skip/;715s/(self.current_header.content_size() - offset) as usize/self.current_header.content_size() - offset/;719s/len: usize/len: u64/;721s/(scratch.len())/scratch.len() as u64/;723s/scratch.len()/scratch.len() as u64/;726s/\.\.len]/..len as usize]/' src/pxar/src/decoder/mod.rs
sed -i '1034s/(self.range.end - self.range.start) as usize/usize::try_from(self.range.end - self.range.start).unwrap_or(usize::MAX)/' src/pxar/src/accessor/mod.rs
)
# Expand the exact registry archives, verifying them against Cargo.lock before patching.
(cd src/proxmox-backup; cargo tree --locked --offline --target armv7-unknown-linux-gnueabihf -p proxmox-backup-client -p pxar-bin >/dev/null)
sed -i 's/duration.subsec_micros() as libc::suseconds_t/duration.subsec_micros() as _/' cargo/registry/src/*/socket2-0.6.7/src/sys/unix.rs
sed -i 's/tv_usec: micros as suseconds_t,/tv_usec: micros as _,/;s/tv_usec: microseconds,/tv_usec: microseconds as _,/;s/self\.0\.tv_usec$/self.0.tv_usec as suseconds_t/' cargo/registry/src/*/nix-0.{28,29}.0/src/sys/time.rs
sed -i '62s/as libc::suseconds_t/as _/' cargo/registry/src/*/filetime-0.2.30/src/unix/utimes.rs
bash compile.sh --locked --offline
bash package.sh
