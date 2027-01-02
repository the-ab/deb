"""External package admission must preserve the ordinary Git limit and pins."""
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("repository_assets", Path(__file__).parents[1] / "scripts/repository_assets.py")
assets = importlib.util.module_from_spec(spec)
spec.loader.exec_module(assets)


class ReleaseAssets(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        subprocess.run(["git", "init", "-q", self.root], check=True, capture_output=True)
        self.path = self.root / "pool/nas-manager/test_1_amd64.deb"
        self.path.parent.mkdir(parents=True)
        self.path.write_bytes(b"pinned package")
        self.row = {"path": self.path.relative_to(self.root).as_posix(),
                    "url": "https://github.com/the-ab/deb/releases/download/test/test_1_amd64.deb",
                    "bytes": self.path.stat().st_size, "sha256": assets.digest(self.path)}

    def catalogue(self, row):
        (self.root / assets.MANIFEST).write_text(json.dumps({"schema": 1, "assets": [row]}))
        return assets.assets(self.root)

    def test_pinned_untracked_asset_and_cached_fetch(self):
        catalogue = self.catalogue(self.row)
        assets.pool_admission(self.root, self.path, catalogue)
        self.assertEqual(assets.fetch(self.root), catalogue)

    def test_assembly_includes_homepage(self):
        self.catalogue(self.row)
        for name in (".nojekyll", "the-ab-archive-keyring.gpg", "repository.json", "KEYRING.json",
                     "README.md", "README.de.md", "LICENSE"):
            (self.root / name).touch()
        homepage = b"<!doctype html><title>APT repository</title>"
        (self.root / "index.html").write_bytes(homepage)
        with tempfile.TemporaryDirectory() as output, patch.object(assets, "verify_site", return_value=0):
            site = Path(output) / "site"
            assets.assemble(self.root, site)
            self.assertEqual((site / "index.html").read_bytes(), homepage)

    def test_tracked_external_payload_refused(self):
        subprocess.run(["git", "-C", self.root, "add", self.row["path"]], check=True)
        with self.assertRaisesRegex(ValueError, "must not be tracked"):
            assets.pool_admission(self.root, self.path, self.catalogue(self.row))

    def test_tamper_and_link_refused(self):
        self.path.write_bytes(b"changed bytes")
        with self.assertRaisesRegex(ValueError, "SHA256 mismatch"):
            assets.verified(self.path, self.row)
        target = self.path.with_suffix(".original")
        self.path.rename(target)
        self.path.symlink_to(target)
        with self.assertRaisesRegex(ValueError, "regular"):
            assets.verified(self.path, self.row)

    def test_ordinary_git_size_limit_stays_in_force(self):
        with self.path.open("wb") as stream:
            stream.truncate(assets.GIT_POOL_LIMIT)
        with self.assertRaisesRegex(ValueError, "exceeds95MiB"):
            assets.pool_admission(self.root, self.path, {})

    def test_foreign_url_and_traversal_refused(self):
        for changes in ({"url": self.row["url"].replace("the-ab/deb", "other/repo")},
                        {"path": "pool/../test.deb"}, {"path": "/pool/nas-manager/test.deb"}):
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                self.catalogue(dict(self.row, **changes))

    def test_corresponding_source_asset(self):
        source = dict(self.row, path="sources/nas-manager/linux_1.orig.tar.xz",
                      url="https://github.com/the-ab/deb/releases/download/test/linux_1.orig.tar.xz")
        self.assertIn(source["path"], self.catalogue(source))

    def test_github_normalized_debian_backports_filename(self):
        row = dict(self.row, path="pool/nas-manager/linux_1~bpo1_amd64.deb",
                   url="https://github.com/the-ab/deb/releases/download/test/linux_1.bpo1_amd64.deb")
        self.assertIn(row["path"], self.catalogue(row))
        row["url"] = row["url"].replace("1.bpo1", "2.bpo1")
        with self.assertRaises(ValueError):
            self.catalogue(row)


class NanoKVMSources(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.site = self.root / "site"
        self.name = "sources/nanokvm/source.tar.xz"
        self.path = self.site / self.name
        self.path.parent.mkdir(parents=True)
        self.path.write_bytes(b"published")
        self.row = dict(path=self.name, bytes=9, sha256=assets.digest(self.path))
        self.pub = self.site / "publications/nanokvm-2027-01-02.json"
        self.pub.parent.mkdir()
        self.history = self.root / "scripts/nanokvm-history.json"
        self.history.parent.mkdir()
        self.history.write_text("{}")
        self.pub.write_text(json.dumps({"packages": [{"source": self.row}]}))

    def test_existing_source_reused_by_later_packages(self):
        later = self.pub.with_name("nanokvm-2027-01-03.json")
        later.write_text(json.dumps({"packages": [{"source_paths": [self.name]}]}))
        self.assertEqual(assets.nanokvm_sources(self.root, self.site), 1)
        later.write_text(json.dumps({"packages": [{"source_paths": ["sources/nanokvm/missing"]}]}))
        with self.assertRaisesRegex(ValueError, "unlisted"):
            assets.nanokvm_sources(self.root, self.site)

    def test_duplicate_archive_or_changed_pin_rejected(self):
        for change, error in (({"path": self.name + ".copy"}, "reuse existing"),
                              ({"bytes": 10}, "conflicting")):
            self.pub.write_text(json.dumps({"packages": [{"source": self.row}],
                                            "sources": [dict(self.row, **change)]}))
            with self.assertRaisesRegex(ValueError, error):
                assets.nanokvm_sources(self.root, self.site)

    def test_unlisted_archive_rejected(self):
        self.path.with_name("extra.tar.xz").write_bytes(b"extra")
        with self.assertRaisesRegex(ValueError, "unreferenced"):
            assets.nanokvm_sources(self.root, self.site)

    def test_history_download_uses_fixed_commit_and_checks_bytes(self):
        import io
        rev = "a" * 40
        self.history.write_text(json.dumps({rev: [self.path.name]}))
        self.path.unlink()
        for content in (b"incorrect", b"published"):
            response = io.BytesIO(content)
            response.url = "https://raw.githubusercontent.com/the-ab/deb/" + rev + "/" + self.name
            with patch.object(assets.subprocess, "run") as git, patch.object(assets, "urlopen", return_value=response) as get:
                git.return_value.returncode = 1
                if content == b"published":
                    self.assertEqual(assets.nanokvm_sources(self.root, self.site), 1)
                    self.assertEqual(self.path.read_bytes(), content)
                else:
                    with self.assertRaisesRegex(ValueError, "content mismatch"):
                        assets.nanokvm_sources(self.root, self.site)
                    self.assertFalse(self.path.exists())
                get.assert_called_once_with(response.url, timeout=60)

    def test_history_cannot_use_moving_ref(self):
        self.history.write_text(json.dumps({"main": [self.path.name]}))
        with self.assertRaisesRegex(ValueError, "history commit"):
            assets.nanokvm_sources(self.root, self.site)


if __name__ == "__main__":
    unittest.main()
