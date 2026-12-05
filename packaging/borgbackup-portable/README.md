# Building the distribution-independent BorgBackup packages

The `borgbackup` APT component contains one package per architecture. Both use
the same Ubuntu 22.04 ABI baseline and install CPython, OpenSSL and libfuse
under `/usr/lib/borgbackup-portable`. The package links to the supported
distribution's glibc and common system libraries. The system `fusermount3`
and OpenSSH client are available through the recommended packages.

Use the matching Jammy build environment for `amd64` or `armhf`. The ARM
build can run under QEMU user-mode emulation. The two build commands run in
the same disposable container.

```sh
bash /recipe/build-runtime.sh /inputs /build 6
bash /recipe/build-package.sh /inputs /build /output
```

In this example, `/recipe` contains this directory, `/inputs` contains the
verified inputs, `/build` is scratch space and `/output` receives the DEB.
The [source and package manifest](../../publications/borgbackup-1.4.5-portable.json)
links to the versioned source archives. Verify the input locks before reuse.

The shared APT entry selects the native package architecture through APT.
The upgrade test in `check-package.sh` uses this same entry on the five
supported distributions. The fresh-install check also verifies that the
package runs without a system Python installation.
