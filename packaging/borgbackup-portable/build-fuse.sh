#!/bin/bash
set -euo pipefail

if [[ $# != 3 ]]; then
    echo "Usage: $0 SOURCE_DIR BUILD_DIR JOBS" >&2
    exit 2
fi

recipe=$(dirname "$(realpath "$0")")
sources=$(realpath "$1")
build=$(realpath "$2")
jobs=$3
prefix=/usr/lib/borgbackup-portable
export LC_ALL=C.UTF-8 TZ=UTC
export SOURCE_DATE_EPOCH=1796500800
export CFLAGS='-O2 -g0 -fstack-protector-strong -D_FORTIFY_SOURCE=2 -D_FILE_OFFSET_BITS=64 -D_TIME_BITS=64'
export LDFLAGS='-Wl,-z,relro -Wl,-z,now'

(cd "$sources" && sha256sum --strict -c "$recipe/runtime-sources.sha256")
tar -xf "$sources/fuse-3.18.3.tar.gz" -C "$build"
meson setup "$build/fuse-private" "$build/fuse-3.18.3" \
    --prefix=/usr --libdir=lib/borgbackup-portable/lib \
    --includedir=lib/borgbackup-portable/include --bindir=bin --buildtype=release \
    -Dexamples=false -Dtests=false -Dutils=false -Denable-io-uring=false
meson compile -C "$build/fuse-private" -j "$jobs"
meson install -C "$build/fuse-private"
"$prefix/bin/python3.14" -c 'import bz2, ctypes, lzma, ssl, zlib; print(ssl.OPENSSL_VERSION)'
touch "$build/runtime-ready"
