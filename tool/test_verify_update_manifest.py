import tempfile
import unittest
from pathlib import Path
from generate_update_manifest import generate
from verify_release_metadata import CERTIFICATE, sha256


class UpdateManifestTests(unittest.TestCase):
    def test_exact_artifact_binding(self):
        with tempfile.TemporaryDirectory() as tmp:
            apk = Path(tmp) / "zalgps-1.0.0-beta.1.apk"
            apk.write_bytes(b"test fixture")
            result = generate(apk, "1.0.0-beta.1+1", CERTIFICATE)
            self.assertEqual(result["sha256"], sha256(apk))
            self.assertEqual(result["versionCode"], 1)
            self.assertEqual(result["size"], apk.stat().st_size)
            self.assertEqual(result["apkUrl"], "https://github.com/vietkeynet/ZalGPS-releases/releases/download/v1.0.0-beta.1/zalgps-1.0.0-beta.1.apk")
            for version, cert in [("1.0.0-beta.2+2", CERTIFICATE), ("1.0.0-beta.1+0", CERTIFICATE), ("1.0.0-beta.1+1", "wrong")]:
                with self.assertRaises(ValueError):
                    generate(apk, version, cert)
