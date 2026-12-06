# BorgBackup with the distribution runtime

The `stable borgbackup` component has one package for `amd64` and one for
`armhf`. Each includes native Borg modules for Debian Bookworm and Trixie
and Ubuntu Jammy, Noble and Resolute. The launcher selects the build using
the distribution ID and codename and checks the system Python ABI before
loading it. This also covers the two `armhf` time ABIs.

Build the native inputs in their corresponding distribution environments
using [the native recipe](../borgbackup/). Keep the resulting packages
from all five environments in the same directory, then assemble the
published packages on the build host with Python 3.11 or newer,
`dpkg-deb` and `patch`.

```sh
python3 packaging/borgbackup-system/build-combined.py amd64 native packages
python3 packaging/borgbackup-system/build-combined.py armhf native packages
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
