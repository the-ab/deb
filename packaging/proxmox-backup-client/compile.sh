#!/bin/bash
set -euo pipefail
cd src/proxmox-backup
export REPOID=bce28e9fd61111e422ce8c78da06405db5b387b1 PKG_CONFIG_LIBDIR=/usr/lib/arm-linux-gnueabihf/pkgconfig:/usr/share/pkgconfig
export RUST_LIBC_UNSTABLE_GNU_FILE_OFFSET_BITS=64 RUST_LIBC_UNSTABLE_GNU_TIME_BITS=64
export CARGO_PROFILE_RELEASE_LTO=false CARGO_PROFILE_RELEASE_OPT_LEVEL=2 CARGO_PROFILE_RELEASE_DEBUG=0 CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16
cargo build --target armv7-unknown-linux-gnueabihf --release --jobs 7 -p proxmox-backup-client --bin proxmox-backup-client -p pxar-bin --bin pxar "$@"
