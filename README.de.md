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

## BorgBackup

BorgBackup **1.4.5** ist für `amd64` und `armhf` verfügbar. Je System die
Komponente für die installierte Distribution auswählen.

| Distribution | Komponente |
| --- | --- |
| Debian 12 | `borgbackup-bookworm` |
| Debian 13 | `borgbackup-trixie` |
| Ubuntu 22.04 LTS | `borgbackup-jammy` |
| Ubuntu 24.04 LTS | `borgbackup-noble` |
| Ubuntu 26.04 LTS | `borgbackup-resolute` |

Nach Einrichtung des Archivschlüssels die Quelle unter
`/etc/apt/sources.list.d/the-ab-borgbackup.sources` speichern. Das folgende
Beispiel gilt für Debian 13 auf `amd64`. Die Komponente aus der Tabelle
übernehmen und die Ausgabe von `dpkg --print-architecture` als Architektur
eintragen. Eine früher verwendete zusätzliche BorgBackup-Quelle in APT
deaktivieren und die normalen Debian- oder Ubuntu-Quellen für Abhängigkeiten
beibehalten.

```text
Types: deb
URIs: https://the-ab.github.io/deb/
Suites: stable
Components: borgbackup-trixie
Architectures: amd64
Signed-By: /usr/share/keyrings/the-ab-archive-keyring.gpg
```

```sh
sudo apt update
apt-cache policy borgbackup
sudo apt install borgbackup
borg --version
```

In `apt-cache policy` sollte die Version mit `+theab1~` und der passenden
Komponente als Kandidat erscheinen. [Paket- und Quellmanifest](publications/borgbackup-1.4.5.json)
