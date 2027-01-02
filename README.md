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

For existing SD20 installations with Gluur and direct HDMI capture (V4L2) on `riscv64`. Both variants use the same four packages. Older camera stacks require a matching base image first.

| Package | Current | Previous |
| --- | --- | --- |
| nanokvm-kernel | `6.18.60+nanokvm1524-1` | `6.18.60+nanokvm1523-1` |
| nanokvm-console | `1.0.0~rc.20-1` | `1.0.0~rc.19-1` |
| nanokvm-capture | `1522-1` | `1521-1` |
| nanokvm-platform | `1466-7+doc1` | `1466-6+doc1` |

Kernel #1524 requires RC 20 and #1523 requires RC 19. **Both require capture 1522-1**, including on rollback. RC 20 shows measured HDMI Hz independently of the FPS limit. Automatic resolution follows the input up to 1920 × 1080. Certain VGA and 27 MHz timings remain unsupported.

Use one NanoKVM source. For new setups install the verified archive key above at `/etc/apt/keyrings/the-ab-nanokvm.gpg`, the [Deb822 source](sources/nanokvm/nanokvm-public.sources) at `/etc/apt/sources.list.d/nanokvm.sources` and the [preferences](sources/nanokvm/nanokvm-public.pref) at `/etc/apt/preferences.d/nanokvm.pref`. For a signed local mirror change only the URI. Keep suite and component `stable/nanokvm`.

Eject virtual media and check the simulated transaction before upgrading. Expect a brief web console interruption.

```sh
sudo apt-get update
apt policy nanokvm-platform nanokvm-capture nanokvm-console nanokvm-kernel
apt-get -s install --only-upgrade nanokvm-platform nanokvm-capture nanokvm-console nanokvm-kernel
sudo apt-get --no-remove install --only-upgrade nanokvm-platform nanokvm-capture nanokvm-console nanokvm-kernel
sudo nanokvm-kernel status
```

After APT exits the service automatically prepares a changed kernel. Wait for a pending trial before rebooting the NanoKVM. Local checks confirm successful boots. Recovery requires Linux and the helper to start. Check `uname -v` and `sudo nanokvm-kernel status` after reboot. The `avc1461` suffix in `uname -r` identifies the ABI.

[Package sources](sources/nanokvm/nano-source-1524-rc20.tar.xz) · [Source guide](sources/nanokvm/README.md) · [Linux 6.18.60](https://the-ab.github.io/deb/sources/nanokvm/linux-6.18.60.tar.xz) · [Versions and checksums](publications/nanokvm-2027-01-02.json)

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
