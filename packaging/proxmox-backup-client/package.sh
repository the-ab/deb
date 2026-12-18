#!/bin/bash
set -euo pipefail
export SOURCE_DATE_EPOCH=1797619500 LC_ALL=C
v=4.2.15-1+theab2
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
docs="$stage/usr/share/doc/proxmox-backup-client"
mkdir -p "$stage/usr/bin" "$docs" "$stage/DEBIAN"
dir=src/proxmox-backup/target/armv7-unknown-linux-gnueabihf/release
for cmd in proxmox-backup-client pxar; do
  prog="$stage/usr/bin/$cmd"
  install -m755 "$dir/$cmd" "$prog"
  arm-linux-gnueabihf-strip --strip-unneeded "$prog"
  arm-linux-gnueabihf-readelf -h "$prog" | grep 'hard-float ABI'
  arm-linux-gnueabihf-readelf -Ws "$prog" >"$stage/symbols"
  for symbol in __fstat64_time64 ftruncate64 lseek64; do grep -q "$symbol@" "$stage/symbols"; done
  rm "$stage/symbols"
done
cp src/proxmox-backup/debian/copyright "$docs/copyright"
cp AGPL-3.0 "$docs/AGPL-3.0"
cat > "$docs/README.Debian" <<'TXT'
Unofficial the-ab ARMv7 (armhf) build for Ubuntu 22.04, 24.04 and 26.04 LTS
and Debian 12 and 13. APT selects the system OpenSSL 3 library.
64-bit file offsets, timestamps and archive byte counters. No FUSE
mount, map or unmap commands in this build. Use backup, restore and pxar.
No server, scheduler or embedded runtime is installed.
Check PATH for an existing manual installation, especially /usr/local/bin.
Corresponding source, dependency licenses and build scripts
https://the-ab.github.io/deb/sources/pbs-client/proxmox-backup-client_4.2.15-1+theab2.tar.xz
https://github.com/the-ab/deb/tree/main/packaging/proxmox-backup-client
TXT
python3 - "$docs" <<'PY'
from pathlib import Path
import sys, gzip
root=Path(sys.argv[1])
with gzip.GzipFile(filename=str(root/'third-party-notices.gz'),mode='wb',mtime=0) as f:
 for crate in sorted(Path('cargo/registry/src').glob('*/*')):
  f.write(('\n'+crate.name+'\n').encode())
  for n in sorted(crate.iterdir()):
   if n.is_file() and n.name.upper().startswith(('COPYING','LICENSE','NOTICE','COPYRIGHT')):
    f.write(n.read_bytes()+b'\n')
PY
cat > "$stage/DEBIAN/control" <<EOF
Package: proxmox-backup-client
Version: $v
Section: admin
Priority: optional
Architecture: armhf
Maintainer: the-ab <the-ab@users.noreply.github.com>
Installed-Size: $(du -sk "$stage/usr"|cut -f1)
Depends: libc6 (>= 2.34), libgcc-s1, libacl1, libcrypt1, libssl3 | libssl3t64, libuuid1, libzstd1, ca-certificates
Homepage: https://pbs.proxmox.com/
Description: Proxmox Backup client and pxar for Debian and Ubuntu on ARMv7
 Unofficial the-ab build with 64-bit archive offsets for backup and restore.
 This build omits the FUSE mount, map and unmap commands.
EOF
chmod 0644 "$docs"/* "$stage/DEBIAN/control"
chmod 0755 "$stage" "$stage/DEBIAN"
dpkg-deb --root-owner-group -Zxz -z6 --build "$stage" "proxmox-backup-client_${v}_armhf.deb"
sha256sum "proxmox-backup-client_${v}_armhf.deb"
