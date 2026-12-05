#!/bin/bash
set -euo pipefail

if [[ $# != 3 ]]; then
    echo "Usage: $0 SOURCE_DIR BUILD_DIR OUTPUT_DIR" >&2
    exit 2
fi

recipe=$(dirname "$(realpath "$0")")
sources=$(realpath "$1")
build=$(realpath "$2")
output=$(realpath "$3")
prefix=/usr/lib/borgbackup-portable
python="$prefix/bin/python3.14"
version=1.4.5-1+theab2
architecture=$(dpkg --print-architecture)
export LC_ALL=C.UTF-8 TZ=UTC DEBIAN_FRONTEND=noninteractive
export SOURCE_DATE_EPOCH=1796500800
export CFLAGS='-O2 -g0 -fstack-protector-strong -D_FORTIFY_SOURCE=2 -D_FILE_OFFSET_BITS=64 -D_TIME_BITS=64'
export LDFLAGS='-Wl,-z,relro -Wl,-z,now'
export PKG_CONFIG_PATH="$prefix/lib/pkgconfig"
export SETUPTOOLS_SCM_PRETEND_VERSION_FOR_BORGBACKUP=1.4.5
umask 022

test -f "$build/runtime-ready"
(cd "$sources" && sha256sum --strict -c "$recipe/borg-sources.sha256")
apt-get install -y --no-install-recommends gpg gpgv
work=$(mktemp -d "$build/package.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir -m 700 "$work/gpg"
tar -xOf "$sources/borgbackup_1.4.5-1.debian.tar.xz" debian/upstream/signing-key.asc |
    gpg --no-options --homedir "$work/gpg" --batch --dearmor > "$work/upstream.gpg"
gpgv --keyring "$work/upstream.gpg" "$sources/borgbackup_1.4.5.orig.tar.gz.asc" \
    "$sources/borgbackup_1.4.5.orig.tar.gz"

compiler=()
binary_wheels=()
source_packages=()
while read -r role hash file url; do
    printf '%s  %s\n' "$hash" "$sources/$file" | sha256sum --strict -c
    case "$role:$file" in
        build:*.whl) compiler+=("$sources/$file") ;;
        runtime:*.whl) binary_wheels+=("$sources/$file") ;;
        runtime:*.tar.gz) source_packages+=("$sources/$file") ;;
        *) echo "Unexpected Python input: $role $file" >&2; exit 2 ;;
    esac
done < "$recipe/python-inputs.lock"

tar -xf "$sources/borgbackup_1.4.5.orig.tar.gz" -C "$work"
borg="$work/borgbackup-1.4.5"
printf '\ninclude src/borg/paperkey.html\n' >> "$borg/MANIFEST.in"
"$python" -m pip install --no-index --no-deps --target "$work/toolchain" \
    "${compiler[@]}" "$sources/packaging-26.4-py3-none-any.whl"
PYTHONPATH="$work/toolchain" LD_LIBRARY_PATH="$prefix/lib" \
    "$python" -m pip wheel --no-index --no-deps --no-build-isolation \
        --wheel-dir "$work/wheels" "$borg" "${source_packages[@]}"

package="$work/package"
runtime="$package$prefix"
site="$runtime/lib/python3.14/site-packages"
doc="$package/usr/share/doc/borgbackup"
mkdir -p "$package/DEBIAN" "$package/usr/bin" "$package/usr/lib" "$doc"
cp -a "$prefix" "$runtime"
rm -rf "$runtime/include" "$runtime/share" "$runtime/lib/pkgconfig" \
    "$runtime/lib/python3.14/ensurepip" "$runtime/lib/python3.14/idlelib" \
    "$runtime/lib/python3.14/tkinter" "$runtime/lib/python3.14/turtledemo" \
    "$runtime/lib/python3.14"/config-* "$site/pip" "$site"/pip-*.dist-info
rm -f "$runtime/bin"/pip* "$runtime/bin"/idle* "$runtime/bin"/pydoc* "$runtime/bin"/python*-config
find "$runtime/lib" -type f -name '*.a' -delete

"$python" -m pip install --no-index --no-deps --no-compile --target "$site" \
    "$work"/wheels/*.whl "${binary_wheels[@]}"
# pip stages scripts even with --target. The package supplies its own entry points.
rm -rf "$site/bin"
test -s "$site/borg/paperkey.html"
find "$runtime" -type f -name '*.pyc' -delete
find "$runtime" -depth -type d -name __pycache__ -empty -delete
for command in borg borgfs; do
    cat > "$package/usr/bin/$command" <<'PYTHON'
#!/usr/lib/borgbackup-portable/bin/python3.14 -I
from borg.archiver import main

if __name__ == "__main__":
    main()
PYTHON
    chmod 755 "$package/usr/bin/$command"
done
ln -s borg "$package/usr/bin/borgbackup"

install -d "$package/usr/share/man/man1"
for page in "$borg"/docs/man/*.1; do
    gzip -n -c "$page" > "$package/usr/share/man/man1/${page##*/}.gz"
done
ln -s borg.1.gz "$package/usr/share/man/man1/borgbackup.1.gz"
install -Dm0644 "$borg/scripts/shell_completions/bash/borg" "$package/usr/share/bash-completion/completions/borg"
install -Dm0644 "$borg/scripts/shell_completions/fish/borg.fish" "$package/usr/share/fish/vendor_completions.d/borg.fish"
install -Dm0644 "$borg/scripts/shell_completions/zsh/_borg" "$package/usr/share/zsh/vendor-completions/_borg"

install -m 644 "$borg/LICENSE" "$doc/copyright"
install -m 644 "$borg/AUTHORS" "$doc/AUTHORS"
install -m 644 "$build/Python-3.14.10/LICENSE" "$doc/cpython-LICENSE"
install -m 644 "$build/fuse-3.18.3/LICENSE" "$doc/libfuse-LICENSE"
install -m 644 "$build/fuse-3.18.3/LGPL2.txt" "$doc/libfuse-LGPL2.txt"
install -m 644 "$build/fuse-3.18.3/GPL2.txt" "$doc/libfuse-GPL2.txt"
install -m 644 "$build/openssl-3.5.10/LICENSE.txt" "$doc/openssl-LICENSE"

dependencies="$work/dependencies"
printf '%s\n' 'ca-certificates' 'libc6 (>= 2.35)' > "$dependencies"
while IFS= read -r -d '' elf; do
    needed=$(readelf -d "$elf" | sed -n 's/.*(NEEDED).*\[\(.*\)\].*/\1/p')
    if grep -Eq '^lib(ssl|crypto|fuse3)\.so\.' <<< "$needed"; then
        relative=$(realpath --relative-to="$(dirname "$elf")" "$runtime/lib")
        patchelf --set-rpath "\$ORIGIN/$relative" "$elf"
    fi
    strip --strip-unneeded "$elf"
    while IFS= read -r soname; do
        case "$soname" in
            ''|ld-linux*.so.*|libc.so.*|libm.so.*|libdl.so.*|libpthread.so.*|librt.so.*|libutil.so.*) continue ;;
            libssl.so.3|libcrypto.so.3|libfuse3.so.*) test -f "$runtime/lib/$soname"; continue ;;
            libacl.so.1) dependency=libacl1 ;;
            libatomic.so.1) dependency=libatomic1 ;;
            libbz2.so.1.0) dependency=libbz2-1.0 ;;
            libexpat.so.1) dependency=libexpat1 ;;
            libffi.so.8) dependency=libffi8 ;;
            libgcc_s.so.1) dependency=libgcc-s1 ;;
            liblz4.so.1) dependency=liblz4-1 ;;
            liblzma.so.5) dependency=liblzma5 ;;
            libuuid.so.1) dependency=libuuid1 ;;
            libxxhash.so.0) dependency=libxxhash0 ;;
            libz.so.1) dependency=zlib1g ;;
            libzstd.so.1) dependency=libzstd1 ;;
            *) echo "Unmapped runtime library: $soname ($elf)" >&2; exit 2 ;;
        esac
        printf '%s\n' "$dependency" >> "$dependencies"
    done <<< "$needed"
done < <(find "$runtime" -type f \( -name 'python3.14' -o -name '*.so*' \) -print0)

depends=$(sort -u "$dependencies" | paste -sd ',' - | sed 's/,/, /g')
installed_size=$(du -sk "$package" | cut -f1)
cat > "$package/DEBIAN/control" <<EOF
Package: borgbackup
Version: $version
Architecture: $architecture
Section: admin
Priority: optional
Maintainer: the-ab <the-ab@users.noreply.github.com>
Installed-Size: $installed_size
Depends: $depends
Recommends: fuse3, openssh-client
Homepage: https://www.borgbackup.org/
Description: deduplicating and compressing backup program
 BorgBackup creates encrypted or unencrypted, compressed and deduplicated
 backups on local storage and on remote Borg repositories over SSH.
 .
 This package uses the the-ab private Python runtime for the supported
 Debian and Ubuntu releases.
EOF
(
    cd "$package"
    find usr -type f -print0 | LC_ALL=C sort -z | xargs -0 md5sum > DEBIAN/md5sums
)
name="borgbackup_${version}_${architecture}.deb"
dpkg-deb --root-owner-group -Zxz --build "$package" "$output/.$name"
mv "$output/.$name" "$output/$name"
