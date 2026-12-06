# BorgBackup with the distribution runtime

The `stable borgbackup` component has one package per architecture.
The `amd64`, `armhf` and `arm64` packages include native Borg modules for
Debian Bookworm and Trixie and Ubuntu Jammy, Noble and Resolute. The
`i386` package includes the Debian builds and limits its Python dependency
to the releases' system ABIs. The launcher selects the build using the
distribution ID and codename and checks its Python ABI before loading it.
This also covers the two `armhf` time ABIs.

Build the native inputs in their corresponding distribution environments
using [the native recipe](../borgbackup/). Keep the resulting packages
for the supported distributions in the same directory, then assemble the
published packages on the build host with Python 3.11 or newer,
`dpkg-deb` and `patch`.
For container builds, use `linux/arm64` for `arm64` and `linux/386` for `i386`.

```sh
python3 packaging/borgbackup-system/build-combined.py amd64 native packages
python3 packaging/borgbackup-system/build-combined.py armhf native packages
python3 packaging/borgbackup-system/build-combined.py arm64 native packages
python3 packaging/borgbackup-system/build-combined.py i386 native packages
```

APT pulls Python, OpenSSL and the other runtime libraries from the enabled
distribution sources. Archive mounts use the distribution's FUSE packages.
Ubuntu 24.04 armhf uses `python3-llfuse` with `libfuse2t64`. Its
`python3-pyfuse3` 3.3.0 binding reports incorrect file sizes and timestamps
in mounts. The assembly recipe applies the backend workaround to that
variant.

The launcher disables bytecode writes. On install or upgrade, the pre-install
script removes generated CPython caches in the old portable runtime and in
the current package's module tree, and prunes empty legacy directories.

Run `check-package.sh ARCHIVE_URI PUBLIC_KEYRING upgrade` against a signed
test archive for the transition from `theab2`, or use `upgrade-system` for
the transition from `theab3`. Use `fresh` to test a clean installation.
Set `CHECK_FUSE=1` in an environment that allows access to `/dev/fuse`
to verify an actual mount.
