# the-ab APT-Repository

[English](README.md)

Gemeinsame signierte APT-Quelle **https://the-ab.github.io/deb/**.

## Client-Konfiguration

ODROID-Images ab 1.0.1 enthalten Archivschlüssel und APT-Quelle bereits. Bei einer anderen Installation den öffentlichen Schlüssel herunterladen und vor dem Einrichten prüfen.

```sh
curl -fsSLo the-ab-archive-keyring.gpg https://the-ab.github.io/deb/the-ab-archive-keyring.gpg
gpg --show-keys --with-fingerprint the-ab-archive-keyring.gpg
# Erwartet: E853 46CA 2461 E1FA 45AC 7C7C D85B C090 497C E8B9
sudo install -m 644 the-ab-archive-keyring.gpg /usr/share/keyrings/the-ab-archive-keyring.gpg
```

Auf einem ODROID-U3 mit `armhf` die Quelle speichern unter `/etc/apt/sources.list.d/the-ab-odroid-u3.sources`:

```text
Types: deb
URIs: https://the-ab.github.io/deb/
Suites: stable
Components: main u3
Architectures: armhf
Signed-By: /usr/share/keyrings/the-ab-archive-keyring.gpg
```

Anschließend `sudo apt update` ausführen. Komponente und Architektur passend zum System wählen. Updates und Wiederherstellung für ODROID-U3 beschreibt die [Kernelupdate-Anleitung](https://github.com/the-ab/ODROID/blob/main/docs/KERNEL-UPDATES.de.md).

## NanoKVM Lite und Full

Für vorhandene SD20-Systeme mit Gluur und direkter HDMI-Aufnahme (V4L2) auf `riscv64`. Beide Varianten erhalten dieselben vier Pakete. Eine Installation mit altem Kameratreiber benötigt zuerst ein passendes Basisimage.

| Paket | Aktuell | Vorgänger |
| --- | --- | --- |
| nanokvm-kernel | `6.18.60+nanokvm1524-1` | `6.18.60+nanokvm1523-1` |
| nanokvm-console | `1.0.0~rc.20-1` | `1.0.0~rc.19-1` |
| nanokvm-capture | `1522-1` | `1521-1` |
| nanokvm-platform | `1466-7+doc1` | `1466-6+doc1` |

Kernel #1524 benötigt RC 20, #1523 benötigt RC 19. **Beide benötigen Aufnahme 1522-1**, auch beim Rückwechsel. RC 20 zeigt die gemessene HDMI-Frequenz unabhängig von der FPS-Grenze an. Die Automatik übernimmt die Eingangsgröße bis 1920 × 1080. Einzelne VGA- und 27-MHz-Timings bleiben eingeschränkt.

Eine vorhandene NanoKVM-Quelle nur einmal einrichten. Für neue Installationen den oben geprüften Schlüssel unter `/etc/apt/keyrings/the-ab-nanokvm.gpg` ablegen. Die [Deb822-Quelle](sources/nanokvm/nanokvm-public.sources) nach `/etc/apt/sources.list.d/nanokvm.sources` und die [Prioritäten](sources/nanokvm/nanokvm-public.pref) nach `/etc/apt/preferences.d/nanokvm.pref` kopieren. Für einen signierten lokalen Spiegel nur die URI ändern. Suite und Komponente bleiben `stable/nanokvm`.

Vor dem Upgrade virtuelle Medien auswerfen. Den simulierten Paketwechsel prüfen. Die Webkonsole kann beim Update kurz aussetzen.

```sh
sudo apt-get update
apt policy nanokvm-platform nanokvm-capture nanokvm-console nanokvm-kernel
apt-get -s install --only-upgrade nanokvm-platform nanokvm-capture nanokvm-console nanokvm-kernel
sudo apt-get --no-remove install --only-upgrade nanokvm-platform nanokvm-capture nanokvm-console nanokvm-kernel
sudo nanokvm-kernel status
```

Nach Abschluss von APT bereitet der Dienst einen geänderten Kernel automatisch vor. Erst bei anstehendem Teststart (`pending`) das NanoKVM geordnet neu starten. Die lokalen Prüfungen bestätigen den Start automatisch. Die Wiederherstellung setzt voraus, dass Linux und der Starthelfer anlaufen. Danach `uname -v` und `sudo nanokvm-kernel status` prüfen. Der Suffix `avc1461` in `uname -r` bezeichnet die ABI.

[Paketquellen](sources/nanokvm/nano-source-1524-rc20.tar.xz) · [Quellen nach Paket](sources/nanokvm/README.md) · [Linux 6.18.60](https://the-ab.github.io/deb/sources/nanokvm/linux-6.18.60.tar.xz) · [Versionen und Prüfsummen](publications/nanokvm-2027-01-02.json)

## Proxmox Backup Client 4.2.15

Die inoffizielle Paketrevision `4.2.15-1+theab2` für ARMv7 (`armhf`, z. B. ODROID-XU4) unterstützt Ubuntu 22.04, 24.04 und 26.04 LTS sowie Debian 12 und 13. Nach Einrichtung des Archivschlüssels diesen Eintrag in `/etc/apt/sources.list.d/the-ab-pbs-client.sources` speichern.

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

Das Paket enthält den Client und `pxar` für Backup und Wiederherstellung. Die FUSE-Befehle `mount`, `map` und `unmap` entfallen bei diesem Build. Wer `theab1` bereits über APT installiert hat, erhält die neue Revision mit `sudo apt update` und `sudo apt upgrade`. Bei früherer manueller Installation die Pfade in Skripten und Cronjobs prüfen. Eine ältere Datei in `/usr/local/bin` kann Vorrang haben. [Build und Quellen](https://github.com/the-ab/deb/tree/main/packaging/proxmox-backup-client).

## BorgBackup

BorgBackup **1.4.5** ist für `amd64`, `armhf` und `arm64` auf Debian 12
und 13 sowie Ubuntu 22.04, 24.04 und 26.04 LTS verfügbar. Das `i386`-Paket
unterstützt Debian 12 und den 32-Bit-Userspace von Debian 13, etwa in einer
Chroot auf einem `amd64`-Host. Auf allen unterstützten Systemen gilt
dieselbe Komponente `borgbackup`. APT wählt die Architektur automatisch.

Nach Einrichtung des Archivschlüssels die Quelle unter
`/etc/apt/sources.list.d/the-ab-borgbackup.sources` speichern. Falls dort bereits
eine distributionsspezifische BorgBackup-Komponente steht, diesen
BorgBackup-Eintrag wie unten ersetzen. Die normalen Debian- oder
Ubuntu-Quellen liefern die Systemabhängigkeiten.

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

In `apt-cache policy` sollte `1.4.5-1+theab4` aus der Komponente `borgbackup`
als Kandidat erscheinen. Borg nutzt Python und OpenSSL vom System. Die
empfohlenen Systempakete stellen FUSE für `borg mount` bereit. Auf Ubuntu
24.04 armhf verwendet Borg `python3-llfuse`. Updates für diese
Abhängigkeiten kommen über die APT-Quellen der Distribution.
Beim Paketupgrade werden Python-Bytecode-Caches der Vorgängerversionen bereinigt.
[Paket- und Quellmanifest für amd64 und armhf](publications/borgbackup-1.4.5-system-cache.json)
· [Paket- und Quellmanifest für arm64 und i386](publications/borgbackup-1.4.5-extra-arches.json)

In der Git-Historie liegen das [erste distributionsspezifische Manifest](https://github.com/the-ab/deb/blob/99ec6b9f2606f5d00543f5901aee12c7dfa87b96/publications/borgbackup-1.4.5.json), das [Manifest der portablen Variante](https://github.com/the-ab/deb/blob/99ec6b9f2606f5d00543f5901aee12c7dfa87b96/publications/borgbackup-1.4.5-portable.json) sowie ihre [Build-Anleitung](https://github.com/the-ab/deb/tree/99ec6b9f2606f5d00543f5901aee12c7dfa87b96/packaging/borgbackup-portable) und [Quellarchive](https://github.com/the-ab/deb/tree/99ec6b9f2606f5d00543f5901aee12c7dfa87b96/sources/borgbackup-portable).
