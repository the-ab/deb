# the-ab APT repository

[Deutsch](README.de.md)

Shared signed APT repository at **https://the-ab.github.io/deb/**.

## Client configuration

ODROID images from 1.0.1 already include the keyring and source entry. For another installation, download and inspect the public key before installing it:

```sh
curl -fsSLo the-ab-archive-keyring.gpg https://the-ab.github.io/deb/the-ab-archive-keyring.gpg
gpg --show-keys --with-fingerprint the-ab-archive-keyring.gpg
# Expected: E853 46CA 2461 E1FA 45AC 7C7C D85B C090 497C E8B9
sudo install -m 644 the-ab-archive-keyring.gpg /usr/share/keyrings/the-ab-archive-keyring.gpg
```

On an appropriate armhf U3 system, save this as `/etc/apt/sources.list.d/the-ab-odroid-u3.sources`:

```text
Types: deb
URIs: https://the-ab.github.io/deb/
Suites: stable
Components: main u3
Architectures: armhf
Signed-By: /usr/share/keyrings/the-ab-archive-keyring.gpg
```

Run `sudo apt update`. Select the component and architecture for your system. For ODROID-U3 updates and recovery, see the [kernel update guide](https://github.com/the-ab/ODROID/blob/main/docs/KERNEL-UPDATES.md).

## NanoKVM Lite and Full

Console, platform, capture and kernel packages are for existing SD20 systems running the direct HDMI stack (Linux build 1517, `riscv64`). Check `uname -v` for the active build. Older camera stacks such as #1490 first require a matching base image. A console update briefly restarts the app. Kernel updates are staged separately and require a verified trial boot.

Install the verified public archive key at `/etc/apt/keyrings/the-ab-nanokvm.gpg`. Use one source with suite `stable` and component `nanokvm`. For a local mirror change the URI to the corresponding URL ending in `/the-ab`. Local stable channels in the web interface require RC 12 or RC 11 revision 4.



```sh
sudo apt update
apt policy nanokvm-console nanokvm-platform nanokvm-capture nanokvm-kernel
sudo apt install --only-upgrade nanokvm-platform nanokvm-capture nanokvm-console
```

RC 14 enables automatic mouse calibration on Lite and Full when no setting has been saved. Explicit off and manual choices are preserved. For dark backgrounds, select the area manually in the mouse menu. Window fitting only resizes the displayed picture. Upgrading from RC 13 requires only the console package. No device reboot is needed.

```sh
sudo apt install --only-upgrade nanokvm-console
```

**Board detection for earlier installations**. Skip this step if the automatic 1517-3 profile is active. For a first migration eject virtual media, check for pending trials and have a recovery path ready. If a confirmed one-shot trial is still running, a normal boot may be needed first.

```sh
sudo apt install nanokvm-console=1.0.0~rc.14-1+doc1 nanokvm-kernel=6.18.60+nanokvm1517-3
sudo nanokvm-kernel status
sudo nanokvm-kernel trial-auto && sudo systemctl reboot
```

After boot check `sudo nanokvm-kernel status` and `sudo cat /run/nanokvm-oled/profile`. Controls require a supported Full, a confirmed boot and an operational OLED. Legacy Alpha controls stay disabled. Automatic recovery requires Linux to start.

[Package sources](sources/nanokvm/nano-source-1517-rc14.tar.xz) · [RC 13](sources/nanokvm/nano-source-1517-rc13.tar.xz) · [Previous sources](sources/nanokvm/nano-source-1517-rc12.tar.xz) · [Linux 6.18.60](https://github.com/the-ab/deb/releases/download/nanokvm-1517-rc12-sources/linux-6.18.60.tar.xz) · [Checksums and versions](publications/nanokvm-2026-12-31.json)

## Proxmox Backup Client 4.2.15

Unofficial the-ab build `4.2.15-1+theab2` for Ubuntu 22.04, 24.04 and 26.04 LTS and Debian 12 and 13 on ARMv7 (`armhf`, including ODROID-XU4). After installing the archive key, save the following as `/etc/apt/sources.list.d/the-ab-pbs-client.sources`.

```text
Types: deb
URIs: https://the-ab.github.io/deb/
Suites: stable
Components: pbs-client
Architectures: armhf
Signed-By: /usr/share/keyrings/the-ab-archive-keyring.gpg
```

```sh
sudo apt update
sudo apt install proxmox-backup-client
type -a proxmox-backup-client
/usr/bin/proxmox-backup-client version
```

Includes the client and `pxar` for backup and restore. FUSE commands `mount`, `map` and `unmap` are omitted in this build. For an existing `theab1` installation, run `sudo apt update` and `sudo apt upgrade`. Check paths in scripts and cron jobs after a manual installation. A binary in `/usr/local/bin` may take precedence. [Build and sources](https://github.com/the-ab/deb/tree/main/packaging/proxmox-backup-client).

## BorgBackup

BorgBackup **1.4.5** is available for `amd64`, `armhf` and `arm64` on
Debian 12 and 13 and Ubuntu 22.04, 24.04 and 26.04 LTS. The `i386` package
supports Debian 12 and Debian 13's 32-bit userspace, such as a chroot on
an `amd64` host. Use the same `borgbackup` component on every supported
system. APT selects the architecture.

After installing the archive keyring, save the entry below as
`/etc/apt/sources.list.d/the-ab-borgbackup.sources`. If this file already
contains a distribution-specific BorgBackup component, replace its BorgBackup
entry with the one below. Keep the standard distribution sources enabled
for dependencies.

```text
Types: deb
URIs: https://the-ab.github.io/deb/
Suites: stable
Components: borgbackup
Signed-By: /usr/share/keyrings/the-ab-archive-keyring.gpg
```

```sh
sudo apt update
apt-cache policy borgbackup
sudo apt install borgbackup
borg --version
```

`apt-cache policy` should show `1.4.5-1+theab4` from the `borgbackup`
component. Borg uses the system Python and OpenSSL. The recommended system
packages provide FUSE for `borg mount`, with `python3-llfuse` on Ubuntu
24.04 armhf. The distribution's APT sources provide runtime updates.
Package upgrades clean Python bytecode caches from the previous packages.
[Package and source manifest for amd64 and armhf](publications/borgbackup-1.4.5-system-cache.json)
· [Package and source manifest for arm64 and i386](publications/borgbackup-1.4.5-extra-arches.json)

Git history contains the [first distribution-specific manifest](https://github.com/the-ab/deb/blob/99ec6b9f2606f5d00543f5901aee12c7dfa87b96/publications/borgbackup-1.4.5.json), the [portable release manifest](https://github.com/the-ab/deb/blob/99ec6b9f2606f5d00543f5901aee12c7dfa87b96/publications/borgbackup-1.4.5-portable.json), its [build recipe](https://github.com/the-ab/deb/tree/99ec6b9f2606f5d00543f5901aee12c7dfa87b96/packaging/borgbackup-portable) and [source archives](https://github.com/the-ab/deb/tree/99ec6b9f2606f5d00543f5901aee12c7dfa87b96/sources/borgbackup-portable).
