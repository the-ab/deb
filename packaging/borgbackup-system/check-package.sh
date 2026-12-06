#!/bin/bash
set -euo pipefail

if [[ $# != 3 ]]; then
    echo "Usage: $0 ARCHIVE_URI PUBLIC_KEYRING fresh|upgrade|upgrade-system" >&2
    exit 2
fi

. /etc/os-release
architecture=$(dpkg --print-architecture)
mode=$3
expected=1.4.5-1+theab4
prefix=/usr/lib/borgbackup-system
legacy=/usr/lib/borgbackup-portable
python=/usr/bin/python3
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
cat > "$source_entry" <<EOF
Types: deb
URIs: $1
Suites: stable
Components: borgbackup
Signed-By: /usr/share/keyrings/the-ab-borg-test.gpg
EOF
apt-get -o APT::Update::Error-Mode=any update -qq
case "$mode" in
    fresh) old_version=fresh ;;
    upgrade)
        old_version=1.4.5-1+theab2
        apt-get install -y --no-install-recommends "borgbackup=$old_version"
        if [[ $VERSION_CODENAME == noble && $architecture == armhf ]]; then
            apt-get install -y --no-install-recommends python3-pyfuse3
        fi
        test -x "$legacy/bin/python3.14"
        ;;
    upgrade-system)
        old_version=1.4.5-1+theab3
        apt-get install -y "borgbackup=$old_version"
        mkdir -p "$legacy/lib/python3.14/zipfile/__pycache__" "$work/outside/__pycache__"
        printf 'old cache\n' > "$legacy/lib/python3.14/zipfile/__pycache__/__init__.cpython-314.pyc"
        printf 'keep this file\n' > "$legacy/local-note"
        printf 'keep this symlink target\n' > "$work/outside/__pycache__/example.cpython-314.pyc"
        ln -s "$work/outside" "$legacy/linked"
        ;;
    *) echo "Unsupported check mode $mode" >&2; exit 2 ;;
esac
if [[ $mode != fresh ]]; then
    borg init --encryption=repokey
    borg create --compression lz4 ::before fixture
    cache_root=$legacy
    if [[ $mode == upgrade-system ]]; then
        cache_root=$prefix
    fi
    test -n "$(find "$cache_root" -type f -path '*/__pycache__/*' -name '*.pyc' -print -quit)"
fi
policy=$(apt-cache policy borgbackup)
printf '%s\n' "$policy"
grep -Fq "Candidate: $expected" <<< "$policy"
apt-get install -y borgbackup 2>&1 | tee upgrade.log
if grep -Eq 'unable to delete old directory.*/usr/lib/borgbackup-portable' upgrade.log; then
    exit 1
fi
apt-get check
test "$(dpkg-query -W -f='${Architecture}' borgbackup)" = "$architecture"
test "$(borg --version)" = 'borg 1.4.5'
test "$(borgbackup --version | awk '{print $NF}')" = 1.4.5
test "$(borgfs --version | awk '{print $NF}')" = 1.4.5
test "$(dpkg-query -W -f='${Version}' borgbackup)" = "$expected"
test "$(head -n 1 /usr/bin/borg)" = '#!/usr/bin/python3 -IB'
if [[ $mode == upgrade-system ]]; then
    test "$(cat "$legacy/local-note")" = 'keep this file'
    test "$(readlink "$legacy/linked")" = "$work/outside"
    test "$(cat "$work/outside/__pycache__/example.cpython-314.pyc")" = 'keep this symlink target'
    test ! -e "$legacy/lib"
else
    test ! -e "$legacy"
fi
test -s "$prefix/$VERSION_CODENAME/borg/paperkey.html"
test -z "$(find "$prefix" -type f -path '*/__pycache__/*' -name '*.pyc' -print -quit)"

"$python" -IB - "$prefix/$VERSION_CODENAME" <<'PYTHON'
import os
import platform
import ssl
import sys
import sysconfig
from pathlib import Path

from importlib.metadata import distribution

assert sys.executable == "/usr/bin/python3"
variant = Path(sys.argv[1])
sys.path.insert(0, str(variant))
import borg.crypto.low_level as crypto
from borg.fuse_impl import llfuse as fuse_binding
import msgpack

noble_armhf = platform.freedesktop_os_release()["VERSION_CODENAME"] == "noble" and sys.maxsize == 2**31 - 1
expected_binding = "llfuse" if noble_armhf else "pyfuse3"
assert fuse_binding is not None and fuse_binding.__name__ == expected_binding

assert Path(crypto.__file__).is_relative_to(variant), crypto.__file__
assert Path(crypto.__file__).name.endswith(sysconfig.get_config_var("EXT_SUFFIX"))
assert distribution("borgbackup").version == "1.4.5"
for module in (msgpack, fuse_binding):
    assert Path(module.__file__).is_relative_to("/usr/lib/python3/dist-packages"), module.__file__
paths = {fields[-1] for line in Path("/proc/self/maps").read_text().splitlines()
         if (fields := line.split()) and fields[-1].startswith("/")}
fuse_library = "libfuse.so.2" if noble_armhf else "libfuse3.so."
for library in ("libcrypto.so.3", fuse_library):
    matches = {path for path in paths if library in os.path.basename(path)}
    assert matches and all(path.startswith(("/usr/lib/", "/lib/")) and "borgbackup" not in path
                           for path in matches), (library, matches)
    print("System library", library, sorted(matches))
print("System Python", sys.version.split()[0], ssl.OPENSSL_VERSION, fuse_binding.__file__)
PYTHON
if [[ $VERSION_CODENAME == noble && $architecture == armhf && $mode == upgrade ]]; then
    BORG_FUSE_IMPL=pyfuse3 "$python" -IB - "$prefix/$VERSION_CODENAME" <<'PYTHON'
import sys

sys.path.insert(0, sys.argv[1])
import pyfuse3
from borg.fuse_impl import llfuse

assert pyfuse3.__version__ == "3.3.0"
assert llfuse is None, "Ubuntu 24.04 armhf's incompatible FUSE binding must stay disabled"
PYTHON
fi

archives=(after)
if [[ $mode == fresh ]]; then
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
test -z "$(find "$prefix" -type f -path '*/__pycache__/*' -name '*.pyc' -print -quit)"
printf 'CACHE PASS %s/%s %s\n' "$VERSION_CODENAME" "$architecture" "$mode"
printf 'PASS %s/%s: %s -> %s; verified encrypted restore\n' \
    "$VERSION_CODENAME" "$architecture" "$old_version" "$expected"
