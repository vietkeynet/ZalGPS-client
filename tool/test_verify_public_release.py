import copy
import json
import tempfile
import unittest
from pathlib import Path

from generate_update_manifest import generate
from verify_public_release import REPOSITORY, verify
from verify_release_metadata import CERTIFICATE, sha256


class PublicReleaseTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.directory = Path(tmp.name)
        self.version = "1.0.0-beta.1"
        self.build = 1
        self.apk = self.directory / f"zalgps-{self.version}.apk"
        self.apk.write_bytes(b"synthetic APK fixture, not a signed app")
        self.digest = sha256(self.apk)
        self.checksum = self.apk.with_suffix(".apk.sha256")
        self.checksum.write_text(f"{self.digest}  {self.apk.name}\n")
        self.manifest = self.apk.with_suffix(".update.json")
        self.manifest.write_text(json.dumps(generate(
            self.apk, f"{self.version}+{self.build}", CERTIFICATE)))
        prefix = f"https://github.com/{REPOSITORY}/releases/download/v{self.version}/"
        self.release = {
            "tag_name": f"v{self.version}", "draft": True, "prerelease": True,
            "assets": [{"name": p.name, "size": p.stat().st_size,
                        "digest": "sha256:" + sha256(p),
                        "browser_download_url": prefix + p.name}
                       for p in (self.apk, self.checksum, self.manifest)],
        }

    def check(self, release=None, digest=None):
        return verify(self.release if release is None else release, self.directory,
                      self.version, self.build, self.digest if digest is None else digest)

    def refresh(self, path):
        asset = next(a for a in self.release["assets"] if a["name"] == path.name)
        asset.update(size=path.stat().st_size, digest="sha256:" + sha256(path))

    def test_exact_draft_and_published(self):
        self.assertEqual(self.check()["signature"], "REQUIRES_INDEPENDENT_APKSIGNER")
        published = dict(self.release, draft=False, published_at="2026-12-04T00:00:00Z")
        self.assertFalse(self.check(published)["draft"])
        with self.assertRaises(ValueError):
            self.check(dict(self.release, draft=False))

    def test_reject_wrong_independent_digest(self):
        with self.assertRaises(ValueError):
            self.check(digest="a" * 64)

    def test_reject_extra_or_duplicate_assets(self):
        for asset in (self.release["assets"][0], {"name": "source.zip"}):
            with self.assertRaises(ValueError):
                self.check(dict(self.release, assets=self.release["assets"] + [asset]))

    def test_reject_wrong_url_or_asset_digest(self):
        for field, value in (("browser_download_url", "https://example.org/apk"),
                             ("digest", "sha256:" + "0" * 64), ("size", True)):
            release = copy.deepcopy(self.release)
            release["assets"][0][field] = value
            with self.assertRaises(ValueError):
                self.check(release)

    def test_reject_mismatched_manifest_even_with_matching_asset_digest(self):
        original = json.loads(self.manifest.read_text())
        for key, value in (("versionCode", 2), ("schema", True),
                           ("certificateSha256", "0" * 64),
                           ("apkUrl", "https://example.org/apk"),
                           ("applicationId", "other.app"), ("applicationId", "org.traccar.client"),
                           ("certificateSha256", "1779fcc58da759bb71b1b65995039fa1cab6205361d53095005565e8dc52367f"),
                           ("size", 1), ("internalSecret", "fixture")):
            self.manifest.write_text(json.dumps(dict(original, **{key: value})))
            self.refresh(self.manifest)
            with self.assertRaises(ValueError):
                self.check()

    def test_reject_changed_checksum_and_symlink(self):
        self.checksum.write_text(f"{self.digest}  wrong.apk\n")
        self.refresh(self.checksum)
        with self.assertRaises(ValueError):
            self.check()
        self.checksum.unlink()
        self.checksum.symlink_to(self.apk)
        self.refresh(self.checksum)
        with self.assertRaises(ValueError):
            self.check()


if __name__ == "__main__":
    unittest.main()
