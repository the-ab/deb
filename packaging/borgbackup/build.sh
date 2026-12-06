#!/bin/bash
set -euo pipefail

if [[ $# != 3 ]]; then
    echo "Usage: $0 SOURCE_DIR BUILD_WHEELS_DIR OUTPUT_DIR" >&2
    exit 2
fi

recipe=$(dirname "$(realpath "$0")")
sources=$(realpath "$1")
wheels=$(realpath "$2")
output=$(realpath "$3")
export LC_ALL=C.UTF-8 TZ=UTC DEBIAN_FRONTEND=noninteractive
export DEB_BUILD_OPTIONS='parallel=2 nocheck nodoc'
export DEB_BUILD_PROFILES='nocheck nodoc'
export SETUPTOOLS_SCM_PRETEND_VERSION_FOR_BORGBACKUP=1.4.5

. /etc/os-release
architecture=$(dpkg --print-architecture)
case "$VERSION_CODENAME:$architecture" in
    bookworm:amd64|bookworm:armhf|bookworm:arm64|bookworm:i386|\
    trixie:amd64|trixie:armhf|trixie:arm64|trixie:i386|\
    jammy:amd64|jammy:armhf|jammy:arm64|\
    noble:amd64|noble:armhf|noble:arm64|\
    resolute:amd64|resolute:armhf|resolute:arm64) ;;
    *) echo "Unsupported build target $VERSION_CODENAME:$architecture" >&2; exit 2 ;;
esac
version="1.4.5-1+theab1~$VERSION_CODENAME"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

(cd "$sources" && sha256sum --strict -c "$recipe/sources.sha256")
apt-get update -qq
apt-get install -y --no-install-recommends build-essential ca-certificates gpgv gnupg
tar -xOf "$sources/borgbackup_1.4.5-1.debian.tar.xz" debian/upstream/signing-key.asc |
    gpg --no-options --batch --homedir "$work" --dearmor > "$work/upstream.gpg"
gpgv --keyring "$work/upstream.gpg" "$sources/borgbackup_1.4.5.orig.tar.gz.asc" \
    "$sources/borgbackup_1.4.5.orig.tar.gz"

# The Debian .dsc and all its inputs are hash-pinned above. Its upstream
# payload also carries the verified upstream signing key's signature.
cp "$sources"/borgbackup_1.4.5* "$work/"
cd "$work"
dpkg-source --no-check -x borgbackup_1.4.5-1.dsc source
cd source
apt-get -y --no-install-recommends -P nocheck,nodoc build-dep .
printf '\ndocs/man/*.1 usr/share/man/man1/\n' >> debian/borgbackup.install

# Older distribution releases have setuptools and Cython below Borg's
# build requirements. These wheels are used only during compilation.
mkdir "$work/toolchain"
while read -r sha url; do
    file="$wheels/${url##*/}"
    echo "$sha  $file" | sha256sum --strict -c
    python3 -m zipfile -e "$file" "$work/toolchain"
done < "$recipe/build-wheels.lock"
export PYTHONPATH="$work/toolchain"

changelog=$(mktemp)
cat > "$changelog" <<EOF
borgbackup ($version) $VERSION_CODENAME; urgency=medium

  * Build BorgBackup 1.4.5 for the the-ab APT archive.

 -- the-ab <the-ab@users.noreply.github.com>  Sat, 05 Dec 2026 20:00:00 +0000

EOF
cat debian/changelog >> "$changelog"
mv "$changelog" debian/changelog
dpkg-buildpackage -B -us -uc

file="borgbackup_${version}_${architecture}.deb"
test "$(dpkg-deb -f "../$file" Package)" = borgbackup
test "$(dpkg-deb -f "../$file" Version)" = "$version"
test "$(dpkg-deb -f "../$file" Architecture)" = "$architecture"
install -m 0644 "../$file" "$output/.$file"
mv "$output/.$file" "$output/$file"
