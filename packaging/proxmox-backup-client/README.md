# Proxmox Backup client for Debian and Ubuntu armhf

Unofficial the-ab package for ARMv7 hard-float systems such as the ODROID-XU4.
Revision `4.2.15-1+theab2` targets Ubuntu 22.04, 24.04 and 26.04 LTS
and Debian 12 and 13. The package accepts either `libssl3` or `libssl3t64`
from the target system. Existing installations of theab1 on Jammy or
Bookworm can use the regular APT upgrade path.

The binaries are built from upstream Proxmox Backup v4.2.15. This package
installs /usr/bin/proxmox-backup-client and /usr/bin/pxar. A manually
installed binary in /usr/local/bin may take precedence. Check with
`type -a proxmox-backup-client`. Keep your existing keys and backup scripts.

## Build from the matching source archive

Unpack [the complete source bundle](https://the-ab.github.io/deb/sources/pbs-client/proxmox-backup-client_4.2.15-1+theab2.tar.xz)
in a fresh directory on an amd64 Linux builder. Verify its SHA256 against
the [publication manifest](../../publications/pbs-client-4.2.15-1+theab2.json).
From the extracted directory run

```sh
docker build --platform linux/amd64 -t local/pbs-client-cross:jammy - < Dockerfile
docker run --rm --network none --user "$(id -u):$(id -g)" -v "$PWD:/work" local/pbs-client-cross:jammy bash build.sh
```

The Dockerfile obtains the Rust 1.96 toolchain and Ubuntu 22.04 cross libraries.
The build itself uses the supplied original Proxmox source trees, Cargo.lock
and crates.io registry archives. Only run build.sh once per fresh extraction.
fetch.sh documents how to obtain the five upstream Git trees independently.
The sibling revision choices were cross-checked against
[ciroiriarte/pbs-client](https://github.com/ciroiriarte/pbs-client/tree/3cafb24f82ba79dab520951a4230f521924b1cb1).
No files from a previous binary installation are needed.

## ARMv7 changes

- Enable 64-bit offsets and timestamps in glibc bindings. Adapt the timer ABI,
  filesystem constants, timestamp fields and the crypt cost conversion.
- Use 64-bit upload sizes, reused chunk offsets and pxar skip distances even
  where a single in-memory buffer has a 32-bit length.
- Retain the pxar catalog accessor directly. Omit mount, map and unmap because
  Jammy's libfuse uses the older time ABI. Backup, restore and local pxar
  commands use the target system's libraries, including OpenSSL 3.
- No cron entry, configuration, keys, server or private library tree is installed.

Source modifications are provided under AGPL-3.0-or-later for Proxmox code
and the respective original crate licenses for dependency adaptations.
See the source trees and bundled registry archives for individual notices.
