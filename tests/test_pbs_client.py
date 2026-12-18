"""Check the signed ARMv7 client index and its published release inputs."""
import hashlib
import json
import lzma
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
COMPONENT = ROOT / "dists/stable/pbs-client/binary-armhf"


def checksum(path):
    with path.open("rb") as stream:
        digest = hashlib.sha256()
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
        return digest.hexdigest()


class ClientPublication(unittest.TestCase):
    def test_index_variants_and_by_hash(self):
        packages = (COMPONENT / "Packages").read_bytes()
        self.assertEqual(lzma.decompress((COMPONENT / "Packages.xz").read_bytes()), packages)
        for name in ("Packages", "Packages.xz"):
            path = COMPONENT / name
            for algorithm in ("sha256", "sha512"):
                key = hashlib.new(algorithm, path.read_bytes()).hexdigest()
                self.assertEqual((COMPONENT / "by-hash" / algorithm.upper() / key).read_bytes(),
                                 path.read_bytes())

    def test_shared_client_and_rollback(self):
        releases = {}
        for paragraph in (COMPONENT / "Packages").read_text().strip().split("\n\n"):
            fields = dict(line.split(": ", 1) for line in paragraph.splitlines()
                          if line and not line.startswith(" "))
            if fields["Package"] != "proxmox-backup-client":
                continue
            self.assertEqual(fields["Architecture"], "armhf")
            self.assertNotIn(fields["Version"], releases)
            releases[fields["Version"]] = fields
        for revision in ("4.2.15-1+theab1", "4.2.15-1+theab2"):
            row = releases[revision]
            record = json.loads((ROOT / "publications" / f"pbs-client-{revision}.json").read_bytes())
            self.assertEqual(record["version"], revision)
            self.assertEqual(record["binary"], row["Filename"])
            self.assertEqual(record["binary_sha256"], row["SHA256"])
            for name in ("binary", "source"):
                self.assertEqual(checksum(ROOT / record[name]), record[name + "_sha256"])
        dependencies = releases["4.2.15-1+theab2"]["Depends"].split(", ")
        self.assertIn("libssl3 | libssl3t64", dependencies)
        self.assertIn("libc6 (>= 2.34)", dependencies)
        self.assertNotIn("libssl3", dependencies)
        self.assertNotIn("libssl3t64", dependencies)
