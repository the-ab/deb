#!/bin/bash
set -euo pipefail

if [[ $# != 3 ]]; then
    echo "Usage: $0 ARCHIVE_URI PUBLIC_KEYRING fresh|upgrade" >&2
    exit 2
fi

. /etc/os-release
architecture=$(dpkg --print-architecture)
mode=$3
expected=1.4.5-1+theab2
prefix=/usr/lib/borgbackup-portable
python="$prefix/bin/python3.14"
export LC_ALL=C.UTF-8 TZ=UTC DEBIAN_FRONTEND=noninteractive
export BORG_PASSPHRASE='isolated archive test passphrase' BORG_NO_PROGRESS=1

work=$(mktemp -d)
mount_pid=
cleanup() {
    if [[ -n $mount_pid ]]; then
        borg umount "$work/mount" >/dev/null 2>&1 || true
        kill "$mount_pid" 2>/dev/null || true
        wait "$mount_pid" 2>/dev/null || true
    fi
    rm -rf "$work"
}
trap cleanup EXIT
cd "$work"
export BORG_BASE_DIR="$work/borg-state"
export BORG_REPO="$work/encrypted-repo"
mkdir -p fixture/sub restore
printf 'Archive carried across an APT upgrade\n' > fixture/sub/text
printf 'Binary sample \001\002\375\376\377\n' > fixture/binary
ln -s sub/text fixture/link

install -m 0644 "$2" /usr/share/keyrings/the-ab-borg-test.gpg
source_entry=/etc/apt/sources.list.d/the-ab-borg-test.sources
case "$mode" in
    fresh)
        old_version=fresh
        test ! -x /usr/bin/python3
        ;;
    upgrade)
        cat > "$source_entry" <<EOF
Types: deb
URIs: $1
Suites: stable
Components: borgbackup-$VERSION_CODENAME
Signed-By: /usr/share/keyrings/the-ab-borg-test.gpg
EOF
        apt-get -o APT::Update::Error-Mode=any update -qq
        old_version="1.4.5-1+theab1~$VERSION_CODENAME"
        apt-get install -y --no-install-recommends "borgbackup=$old_version"
        borg init --encryption=repokey
        borg create --compression lz4 ::before fixture
        ;;
    *) echo "Unsupported check mode $mode" >&2; exit 2 ;;
esac

cat > "$source_entry" <<EOF
Types: deb
URIs: $1
Suites: stable
Components: borgbackup
Signed-By: /usr/share/keyrings/the-ab-borg-test.gpg
EOF
apt-get -o APT::Update::Error-Mode=any update -qq
policy=$(apt-cache policy borgbackup)
printf '%s\n' "$policy"
grep -Fq "Candidate: $expected" <<< "$policy"
apt-get install -y "borgbackup=$expected"
apt-get check
test "$(dpkg-query -W -f='${Architecture}' borgbackup)" = "$architecture"
test "$(borg --version)" = 'borg 1.4.5'
test "$(borgbackup --version | awk '{print $NF}')" = 1.4.5
test "$(borgfs --version | awk '{print $NF}')" = 1.4.5
"$python" -I -c 'import pyfuse3, msgpack, ssl, sys; assert msgpack.__version__ == "1.2.1"; assert ssl.OPENSSL_VERSION.startswith("OpenSSL 3.5.10 "); assert sys.version_info[:3] == (3, 14, 10)'
test -s "$prefix/lib/python3.14/site-packages/borg/paperkey.html"

archives=(after)
if [[ $mode == fresh ]]; then
    test ! -x /usr/bin/python3
    borg init --encryption=repokey
else
    archives=(before after)
fi
printf 'Timestamp precision test\n' > fixture/timestamp
"$python" -I -c 'import os; stamp = 2_000_000_000_123_456_789; os.utime("fixture/timestamp", ns=(stamp, stamp))'
borg create --compression zstd,3 ::after fixture
borg check --verify-data
for archive in "${archives[@]}"; do
    mkdir "restore/$archive"
    (cd "restore/$archive" && borg extract "::$archive")
    if [[ $archive == before ]]; then
        test ! -e restore/before/fixture/timestamp
        diff -r --no-dereference --exclude=timestamp fixture restore/before/fixture
    else
        diff -r --no-dereference fixture restore/after/fixture
        "$python" -I -c 'import os; assert os.stat("restore/after/fixture/timestamp").st_mtime_ns == 2_000_000_000_123_456_789'
    fi
done

if [[ ${CHECK_FUSE:-0} == 1 ]]; then
    mkdir mount
    borg mount --foreground ::after "$work/mount" > fuse.log 2>&1 &
    mount_pid=$!
    for _ in {1..20}; do
        if mountpoint -q mount; then break; fi
        if ! kill -0 "$mount_pid" 2>/dev/null; then cat fuse.log >&2; exit 1; fi
        sleep 1
    done
    mountpoint -q mount || { cat fuse.log >&2; exit 1; }
    diff -r --no-dereference fixture mount/fixture
    "$python" -I -c 'import os; assert os.stat("mount/fixture/timestamp").st_mtime_ns == 2_000_000_000_123_456_789'
    borg umount "$work/mount"
    wait "$mount_pid"
    mount_pid=
    printf 'FUSE PASS %s/%s\n' "$VERSION_CODENAME" "$architecture"
fi
printf 'PASS %s/%s: %s -> %s; verified encrypted restore\n' \
    "$VERSION_CODENAME" "$architecture" "$old_version" "$expected"
