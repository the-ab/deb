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

Für bestehende SD20-Systeme mit der direkten HDMI-Aufnahme (Linux-Build 1517, `riscv64`) gibt es Konsole, Plattform, Aufnahme und Kernel. Mit `uname -v` den laufenden Build prüfen. Ältere Kameratreiber wie #1490 benötigen zuerst ein passendes Basisimage. Das App-Update startet die Webkonsole kurz neu. Kernelupdates werden getrennt bereitgestellt und benötigen einen geprüften Teststart.

Den oben geprüften öffentlichen Schlüssel unter `/etc/apt/keyrings/the-ab-nanokvm.gpg` ablegen. Genau eine Quelle mit Suite `stable` und Komponente `nanokvm` verwenden. Bei einem lokalen Spiegel die URI durch die entsprechende Adresse mit Pfad `/the-ab` ersetzen. Die Webverwaltung unterstützt diese lokale Kombination ab RC 12 und RC 11 Revision 4.

- [Deb822-Quelle](sources/nanokvm/nanokvm-public.sources) als `/etc/apt/sources.list.d/nanokvm.sources`
- [APT-Prioritäten](sources/nanokvm/nanokvm-public.pref) als `/etc/apt/preferences.d/nanokvm.pref`

```sh
sudo apt update
apt policy nanokvm-console nanokvm-platform nanokvm-capture nanokvm-kernel
sudo apt install --only-upgrade nanokvm-platform nanokvm-capture nanokvm-console
```

RC 14 aktiviert für Lite und Full die automatische Mauskalibrierung, wenn noch keine Einstellung gespeichert ist. Unter **Maus → Mauskalibrierung** bleiben auch „Aus“ und manuell gewählte Bereiche erhalten. Bei einem dunklen Bild lässt sich der Bereich von Hand festlegen. „An Fenster anpassen“ ändert die Darstellungsgröße. Für das Update von RC 13 reicht die Konsole. Das NanoKVM kann eingeschaltet bleiben.

```sh
sudo apt install --only-upgrade nanokvm-console
```

**Geräteerkennung für frühere Installationen**. Wer bereits das gemeinsame Profil mit 1517-3 verwendet, überspringt diesen Schritt. Für die erstmalige Umstellung zuerst alle virtuellen Medien auswerfen und einen Rückweg sicherstellen. Bei einem laufenden oder vorgemerkten Test zuerst den Startstatus klären. Nach einem bestätigten Einmalstart kann zunächst ein regulärer Neustart nötig sein.

```sh
sudo apt install nanokvm-console=1.0.0~rc.14-1+doc1 nanokvm-kernel=6.18.60+nanokvm1517-3
sudo nanokvm-kernel status
sudo nanokvm-kernel trial-auto && sudo systemctl reboot
```

Nach dem Neustart mit `sudo nanokvm-kernel status` und `sudo cat /run/nanokvm-oled/profile` prüfen. Taster sind nur auf unterstützten Full-Platinen nach bestätigtem Start und funktionierendem OLED verfügbar. Frühere Alpha-Platinen bleiben gesperrt. Die automatische Rückkehr setzt einen funktionierenden Linux-Start voraus.

[Paketquellen](sources/nanokvm/nano-source-1517-rc14.tar.xz) · [RC 13](sources/nanokvm/nano-source-1517-rc13.tar.xz) · [Bisherige Quellen](sources/nanokvm/nano-source-1517-rc12.tar.xz) · [Linux 6.18.60](https://github.com/the-ab/deb/releases/download/nanokvm-1517-rc12-sources/linux-6.18.60.tar.xz) · [Prüfsummen und Versionen](publications/nanokvm-2026-12-31.json)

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
