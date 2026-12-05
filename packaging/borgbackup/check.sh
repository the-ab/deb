#!/bin/bash
set -euo pipefail
trap 'printf "Check failed at line %s: %s\n" "$LINENO" "$BASH_COMMAND" >&2' ERR

if [[ $# != 2 ]]; then
    echo "Usage: $0 ARCHIVE_URI PUBLIC_KEYRING" >&2
    exit 2
fi

. /etc/os-release
architecture=$(dpkg --print-architecture)
version="1.4.5-1+theab1~$VERSION_CODENAME"
export LC_ALL=C.UTF-8 TZ=UTC DEBIAN_FRONTEND=noninteractive
export BORG_PASSPHRASE='isolated archive test passphrase' BORG_NO_PROGRESS=1

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
export BORG_BASE_DIR="$work/borg-state"
export BORG_REPO="$work/encrypted-repo"

apt-get -o APT::Update::Error-Mode=any update -qq
apt-get install -y --no-install-recommends borgbackup ca-certificates
old_version=$(dpkg-query -W -f='${Version}' borgbackup)
dpkg --compare-versions "$old_version" lt "$version"
borg --version
mkdir -p fixture/sub restore
printf 'Archive carried across an APT upgrade\n' > fixture/sub/text
dd if=/dev/urandom of=fixture/binary bs=4096 count=8 status=none
ln -s sub/text fixture/link
borg init --encryption=repokey
borg create --compression lz4 ::before fixture

install -m 0644 "$2" /usr/share/keyrings/the-ab-borg-test.gpg
cat > /etc/apt/sources.list.d/the-ab-borg-test.sources <<EOF
Types: deb
URIs: $1
Suites: stable
Components: borgbackup-$VERSION_CODENAME
Architectures: $architecture
Signed-By: /usr/share/keyrings/the-ab-borg-test.gpg
EOF
apt-get -o APT::Update::Error-Mode=any update -qq
policy=$(apt-cache policy borgbackup)
printf '%s\n' "$policy"
grep -Fq "Candidate: $version" <<< "$policy"
apt-get install -y --install-recommends "borgbackup=$version" python3-pyfuse3
apt-get check
test "$(dpkg-query -W -f='${Architecture}' borgbackup)" = "$architecture"
test "$(borg --version)" = 'borg 1.4.5'
test "$(borgbackup --version | awk '{print $NF}')" = 1.4.5
test "$(borgfs --version | awk '{print $NF}')" = 1.4.5
python3 -c 'import borg.compress; import pyfuse3'

borg create --compression zstd,3 ::after fixture
borg check --verify-data
for archive in before after; do
    mkdir "restore/$archive"
    (cd "restore/$archive" && borg extract "::$archive")
    diff -r --no-dereference fixture "restore/$archive/fixture"
done
printf 'PASS %s/%s: %s -> %s; encrypted archives created, verified and restored\n' \
    "$VERSION_CODENAME" "$architecture" "$old_version" "$version"
