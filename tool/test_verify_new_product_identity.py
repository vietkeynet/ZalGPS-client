import json
import tempfile
import unittest
from pathlib import Path

from verify_new_product_identity import APPLICATION_ID, FIRST_VERSION, LEGACY_SIGNER, inspect

# Synthetic certificate only; never the production key or its password.
CERT = "a" * 64


class IdentityGateTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.put("android/app/build.gradle.kts", f'applicationId = "{APPLICATION_ID}"\n')
        self.put("pubspec.yaml", f"version: {FIRST_VERSION}\n")
        self.put("android/app/google-services.json", json.dumps({
            "project_info": {"project_id": "synthetic-project", "project_number": "12345"},
            "client": [{"client_info": {"mobilesdk_app_id": "synthetic", "android_client_info":
                                       {"package_name": APPLICATION_ID}}}]}))
        self.put("lib/firebase_options.dart",
                 "static const FirebaseOptions android = FirebaseOptions(\n"
                 "  appId: 'synthetic',\n"
                 "  projectId: 'synthetic-project',\n"
                 "  messagingSenderId: '12345',\n"
                 ");\n")
        self.put("android/app/src/main/AndroidManifest.xml",
                 '<manifest xmlns:android="http://schemas.android.com/apk/res/android">'
                 '<application><activity><intent-filter><data android:scheme="' +
                 APPLICATION_ID + '"/></intent-filter></activity>'
                 '<provider android:name="org.traccar.client.UpdateFileProvider" '
                 'android:authorities="${applicationId}.updates" android:exported="false"/>'
                 '</application></manifest>')
        for name in ("lib/configuration_import.dart", "lib/main.dart",
                     "lib/update_manifest.dart",
                     "android/app/src/main/kotlin/org/traccar/client/UpdateInstaller.kt",
                     "tool/generate_update_manifest.py", "tool/verify_release_metadata.py"):
            self.put(name, APPLICATION_ID + " " + CERT)

    def put(self, name, text):
        p = self.root / name
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text)

    def test_valid_synthetic_source(self):
        self.assertEqual(inspect(self.root, CERT), [])

    def test_legacy_package(self):
        self.put("android/app/build.gradle.kts", 'applicationId = "org.traccar.client"\n')
        self.assertTrue(inspect(self.root, CERT))

    def test_legacy_version(self):
        self.put("pubspec.yaml", "version: 10.2.0-beta.9+167\n")
        self.assertTrue(inspect(self.root, CERT))

    def test_unapproved_or_old_certificate(self):
        for cert in ("", LEGACY_SIGNER, "0" * 64, "bad"):
            with self.subTest(cert=cert):
                self.assertTrue(inspect(self.root, cert))

    def test_legacy_firebase(self):
        self.put("android/app/google-services.json", json.dumps({"client": [
            {"client_info": {"mobilesdk_app_id": "old", "android_client_info":
                             {"package_name": "org.traccar.client"}}}]}))
        self.assertTrue(inspect(self.root, CERT))

    def test_invalid_firebase(self):
        self.put("android/app/google-services.json", "{}")
        self.assertTrue(inspect(self.root, CERT))

    def test_duplicate_firebase_app(self):
        client = {"client_info": {"mobilesdk_app_id": "synthetic",
                                  "android_client_info": {"package_name": APPLICATION_ID}}}
        self.put("android/app/google-services.json", json.dumps({"client": [client, client]}))
        self.assertTrue(inspect(self.root, CERT))

    def test_stale_flutterfire_options(self):
        path = "lib/firebase_options.dart"
        original = (self.root / path).read_text()
        for old, new, field in (("'synthetic'", "'old'", "appId"),
                                ("'synthetic-project'", "'old-project'", "projectId"),
                                ("'12345'", "'99999'", "messagingSenderId")):
            with self.subTest(field=field):
                self.put(path, original.replace(old, new))
                self.assertIn(f"Firebase Android options mismatch: {field}",
                              inspect(self.root, CERT))

    def test_missing_flutterfire_options(self):
        (self.root / "lib/firebase_options.dart").unlink()
        self.assertTrue(inspect(self.root, CERT))

    def test_duplicate_android_options(self):
        path = "lib/firebase_options.dart"
        original = (self.root / path).read_text()
        self.put(path, original + original)
        self.assertIn("Firebase Android options mismatch: appId", inspect(self.root, CERT))

    def test_deeplink_consumer(self):
        self.put("lib/main.dart", "org.traccar.client")
        self.assertTrue(inspect(self.root, CERT))

    def test_old_native_signer(self):
        self.put("android/app/src/main/kotlin/org/traccar/client/UpdateInstaller.kt",
                 APPLICATION_ID + " " + LEGACY_SIGNER)
        self.assertTrue(inspect(self.root, CERT))

    def test_missing_public_signer_pin(self):
        self.put("lib/update_manifest.dart", APPLICATION_ID)
        self.assertTrue(inspect(self.root, CERT))

    def test_legacy_license_blocks(self):
        path = "android/app/src/main/AndroidManifest.xml"
        self.put(path, (self.root / path).read_text().replace(
            "</application>", '<meta-data android:name="com.transistorsoft.locationmanager.license"/>'
            '</application>'))
        self.assertTrue(inspect(self.root, CERT))

    def test_exported_updater_provider(self):
        path = "android/app/src/main/AndroidManifest.xml"
        self.put(path, (self.root / path).read_text().replace(
            'android:exported="false"', 'android:exported="true"'))
        self.assertTrue(inspect(self.root, CERT))

    def test_missing_file(self):
        (self.root / "lib/main.dart").unlink()
        self.assertTrue(inspect(self.root, CERT))


if __name__ == "__main__":
    unittest.main()
