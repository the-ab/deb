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
export LC_ALL=C.UTF-8 TZ=UTC DEBIAN_FRONTEND=noninteractive
export SOURCE_DATE_EPOCH=1796500800
export CFLAGS='-O2 -g0 -fstack-protector-strong -D_FORTIFY_SOURCE=2 -D_FILE_OFFSET_BITS=64 -D_TIME_BITS=64'
export LDFLAGS='-Wl,-z,relro -Wl,-z,now'

. /etc/os-release
architecture=$(dpkg --print-architecture)
case "$VERSION_CODENAME:$architecture" in
    jammy:amd64) openssl_target=linux-x86_64 ;;
    jammy:armhf) openssl_target=linux-armv4 ;;
    *) echo "Unsupported runtime build target $VERSION_CODENAME:$architecture" >&2; exit 2 ;;
esac
test ! -e "$build/runtime-ready"
(cd "$sources" && sha256sum --strict -c "$recipe/runtime-sources.sha256")

apt-get update -qq
apt-get install -y --no-install-recommends \
    build-essential ca-certificates pkg-config perl xz-utils meson ninja-build patchelf \
    libacl1-dev libbz2-dev libexpat1-dev libffi-dev liblz4-dev liblzma-dev \
    libxxhash-dev libzstd-dev libuuid1 uuid-dev zlib1g-dev

tar -xf "$sources/openssl-3.5.10.tar.gz" -C "$build"
(
    cd "$build/openssl-3.5.10"
    ./Configure "$openssl_target" --prefix="$prefix" --libdir=lib \
        --openssldir="$prefix/ssl" shared no-tests no-apps no-docs
    make -j "$jobs" build_sw
    make install_sw
)
install -d "$prefix/ssl"
ln -s /etc/ssl/certs "$prefix/ssl/certs"
ln -s /etc/ssl/certs/ca-certificates.crt "$prefix/ssl/cert.pem"

tar -xf "$sources/Python-3.14.10.tar.xz" -C "$build"
(
    cd "$build/Python-3.14.10"
    ./configure --prefix="$prefix" --with-openssl="$prefix" --with-openssl-rpath=auto \
        --with-system-expat --disable-test-modules --with-ensurepip=install
    make -j "$jobs"
    make -j "$jobs" install
)

bash "$recipe/build-fuse.sh" "$sources" "$build" "$jobs"
