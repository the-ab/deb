#!/usr/bin/env python3
"""Assemble the five native Borg builds for one package architecture."""

import argparse
import gzip
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path


VERSION = "1.4.5-1+theab4"
SUITES = {"bookworm": "311", "trixie": "313", "jammy": "310", "noble": "312", "resolute": "314"}
RECIPE = Path(__file__).resolve().parent
REQUIRED = {
    "python3", "python3-msgpack", "python3-packaging", "libc6", "libacl1", "liblz4-1",
    "libssl3", "libssl3t64", "libxxhash0", "libzstd1",
}


def dpkg_field(package, field):
    return subprocess.check_output(["dpkg-deb", "-f", package, field], text=True).strip()


def add_native(archive, suite, arch, package, scratch):
    assert dpkg_field(archive, "Package") == "borgbackup", archive
    assert dpkg_field(archive, "Architecture") == arch, archive
    assert dpkg_field(archive, "Version") == f"1.4.5-1+theab1~{suite}", archive
    depends = dpkg_field(archive, "Depends")
    names = {re.split(r"[ :]", field.strip(), maxsplit=1)[0] for field in depends.split(",")}
    if extra := names - REQUIRED:
        raise ValueError(f"{archive.name} has unmapped runtime dependencies: {sorted(extra)}")
    extracted = scratch / f"native-{suite}"
    subprocess.run(["dpkg-deb", "-x", archive, extracted], check=True)
    source = extracted / "usr/lib/python3/dist-packages"
    assert sorted(entry.name for entry in source.iterdir()) == ["borg", "borgbackup-1.4.5.dist-info"], archive
    assert list((source / "borg/crypto").glob(f"low_level.cpython-{SUITES[suite]}-*.so")), archive
    destination = package / "usr/lib/borgbackup-system" / suite
    shutil.copytree(source, destination, symlinks=True)
    if (suite, arch) == ("noble", "armhf"):
        subprocess.run(
            ["patch", "--batch", "--forward", destination / "borg/fuse_impl.py",
             RECIPE / "noble-armhf-fuse.patch"],
            check=True,
        )
    if suite == "bookworm":
        shutil.copytree(extracted / "usr/share", package / "usr/share", symlinks=True)
    with archive.open("rb") as stream:
        sha256 = hashlib.file_digest(stream, "sha256").hexdigest()
    return {"suite": suite, "python_abi": SUITES[suite], "native_sha256": sha256, "native_dependencies": depends}


def build(arch, inputs, output):
    os.environ.setdefault("SOURCE_DATE_EPOCH", "1796551200")
    files = f"borgbackup_{VERSION}_{arch}"
    with tempfile.TemporaryDirectory() as temporary:
        work = Path(temporary)
        package = work / "package"
        binary = package / "usr/bin"
        control = package / "DEBIAN"
        binary.mkdir(parents=True)
        control.mkdir()
        variants = []
        for suite in SUITES:
            archive = inputs / f"borgbackup_1.4.5-1+theab1~{suite}_{arch}.deb"
            variants.append(add_native(archive, suite, arch, package, work))

        shutil.copyfile(RECIPE / "borg-launcher", binary / "borg")
        (binary / "borg").chmod(0o755)
        shutil.copyfile(RECIPE / "preinst", control / "preinst")
        (control / "preinst").chmod(0o755)
        (binary / "borgbackup").symlink_to("borg")
        (binary / "borgfs").symlink_to("borg")
        doc = package / "usr/share/doc/borgbackup"
        (doc / "changelog.Debian.gz").write_bytes(gzip.compress(
            (
                f"borgbackup ({VERSION}) stable; urgency=medium\n\n"
                "  * Clean Python bytecode caches on upgrade and prevent Borg from writing new ones.\n\n"
                " -- the-ab <the-ab@users.noreply.github.com>  Sun, 06 Dec 2026 10:00:00 +0000\n\n"
                "borgbackup (1.4.5-1+theab3) stable; urgency=medium\n\n"
                "  * Use the system Python, OpenSSL and FUSE for each target distribution.\n\n"
                " -- the-ab <the-ab@users.noreply.github.com>  Sun, 06 Dec 2026 08:00:00 +0000\n"
            ).encode(),
            mtime=0,
        ))
        (doc / "system-builds.json").write_text(json.dumps(variants, indent=2) + "\n")
        installed_size = subprocess.check_output(["du", "-sk", package], text=True).split()[0]
        # All supported distributions provide these libraries. The system's
        # native pyfuse3 module carries its own libfuse dependency.
        dependencies = (
            "python3 (>= 3.10~), python3 (<< 3.15~), python3-msgpack (>= 1.0.3), "
            "python3-packaging, libc6 (>= 2.35), libacl1, liblz4-1, "
            "libssl3t64 | libssl3, libxxhash0, libzstd1"
        )
        fuse_binding = "python3-pyfuse3"
        if arch == "armhf":
            # Noble's pyfuse3 3.3.0 ARM build misreads the system libfuse3 stat layout.
            fuse_binding = "python3-pyfuse3 (<< 3.3.0) | python3-pyfuse3 (>= 3.4.0) | python3-llfuse"
        (control / "control").write_text(f"""Package: borgbackup
Version: {VERSION}
Architecture: {arch}
Section: admin
Priority: optional
Maintainer: the-ab <the-ab@users.noreply.github.com>
Installed-Size: {installed_size}
Depends: {dependencies}
Recommends: fuse3, {fuse_binding}, openssh-client
Homepage: https://www.borgbackup.org/
Description: deduplicating and compressing backup program
 BorgBackup creates encrypted or unencrypted, compressed and deduplicated
 backups on local storage and on remote Borg repositories over SSH.
 .
 This package uses the system runtime on Debian 12 and 13 and on
 Ubuntu 22.04, 24.04 and 26.04 LTS.
""")
        hashes = []
        for path in sorted((package / "usr").rglob("*")):
            if path.is_file() and not path.is_symlink():
                with path.open("rb") as stream:
                    digest = hashlib.file_digest(stream, "md5").hexdigest()
                hashes.append(f"{digest}  {path.relative_to(package)}\n")
        (control / "md5sums").write_text("".join(hashes))
        target = output / f"{files}.deb"
        partial = target.with_name("." + target.name)
        subprocess.run(["dpkg-deb", "--root-owner-group", "-Zxz", "--build", package, partial], check=True)
        partial.replace(target)
        (output / f"{files}.json").write_text(json.dumps(variants, indent=2) + "\n")
        print(target)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("architecture", choices=("amd64", "armhf"))
    parser.add_argument("native_packages", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    build(args.architecture, args.native_packages.resolve(), args.output.resolve())


if __name__ == "__main__":
    main()
