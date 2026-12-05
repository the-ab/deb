# Building the BorgBackup packages

The source inputs for BorgBackup 1.4.5 are in
[`sources/borgbackup/1.4.5`](../../sources/borgbackup/1.4.5). The build uses
Debian's 1.4.5-1 packaging, an archive-specific changelog, and the man pages
already generated in the upstream release. The runtime dependencies are
the target distribution's packages.

Run the build as root inside a disposable environment for the target
distribution and architecture. Use a matching Debian or Ubuntu base image.
ARM emulation for Ubuntu 26.04 needs QEMU user mode with `openat2` support
(QEMU 9.2 or newer). A native armhf environment can build directly.
In an emulated Ubuntu 26.04 armhf chroot, use tmpfs for `/tmp` if
`chmod -R` fails there with a directory offset overflow.

From the repository root, prepare the build-only wheels and an output path.

```sh
mkdir -p borg-build-wheels borg-build-output
while read -r sha url; do
    curl -fsSLo "borg-build-wheels/${url##*/}" "$url" || exit
done < packaging/borgbackup/build-wheels.lock
```

For example, build the Debian 13 amd64 package.

```sh
docker run --rm --platform linux/amd64 \
    -v "$PWD/packaging/borgbackup:/recipe:ro" \
    -v "$PWD/sources/borgbackup/1.4.5:/sources:ro" \
    -v "$PWD/borg-build-wheels:/wheels:ro" \
    -v "$PWD/borg-build-output:/output" debian:trixie-slim \
    bash /recipe/build.sh /sources /wheels /output
```

After staging the result in its signed APT component, run `check.sh` in a
fresh container for that target with the APT archive URI and public keyring.
The test creates an encrypted archive with the distribution package,
upgrades via APT, then checks and extracts archives created before and
after the upgrade.
