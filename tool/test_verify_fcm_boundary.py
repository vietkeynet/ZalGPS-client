"""Source-only guard; resolved dependencies and runtime remain release gates."""
import plistlib
import re
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def read(path):
    return (ROOT / path).read_text(encoding="utf-8")

class FcmBoundaryTests(unittest.TestCase):
    def test_direct_firebase_packages(self):
        names = set(re.findall(r"^  (firebase_[a-z_]+):", read("pubspec.yaml"), re.M))
        self.assertEqual(names, {"firebase_core", "firebase_messaging"})

    def test_firebase_imports_are_confined_to_transport(self):
        for file in (ROOT / "lib").rglob("*.dart"):
            for package in re.findall(r"package:(firebase_[a-z_]+)/", file.read_text()):
                with self.subTest(file=file.relative_to(ROOT), package=package):
                    self.assertIn(file.name, {"push_service.dart", "firebase_options.dart"})
                    self.assertIn(package, {"firebase_core", "firebase_messaging"})

    def test_startup_does_not_await_firebase(self):
        main = read("lib/main.dart")
        self.assertNotIn("Firebase.initializeApp", main)
        self.assertNotIn("FirebaseCrashlytics", main)
        self.assertIn("unawaited(PushService.init().catchError(", main)
        self.assertLess(main.index("await ManagedConfigService.init()"),
                        main.index("unawaited(PushService.init()"))

    def test_no_untrusted_fcm_commands_or_enrollment_yet(self):
        push = read("lib/push_service.dart")
        self.assertLess(push.index("defaultTargetPlatform != TargetPlatform.android"),
                        push.index("await Firebase.initializeApp()"))
        for call in ("getToken(", "setAutoInitEnabled(", "onMessage.",
                     "onBackgroundMessage(", "onTokenRefresh.", "subscribeToTopic("):
            self.assertNotIn(call, push)

    def test_native_auto_init_and_analytics_disabled(self):
        ns = "{http://schemas.android.com/apk/res/android}"
        app = ET.parse(ROOT / "android/app/src/main/AndroidManifest.xml")
        metadata = {x.get(ns + "name"): x.get(ns + "value")
                    for x in app.findall("./application/meta-data")}
        self.assertEqual(metadata["firebase_messaging_auto_init_enabled"], "false")
        self.assertEqual(metadata["firebase_analytics_collection_deactivated"], "true")
        with (ROOT / "ios/Runner/Info.plist").open("rb") as f:
            info = plistlib.load(f)
        self.assertIs(info["FirebaseMessagingAutoInitEnabled"], False)
        self.assertIs(info["FIREBASE_ANALYTICS_COLLECTION_DEACTIVATED"], True)

    def test_no_telemetry_build_or_legacy_ios_bundle(self):
        for path in ("android/app/build.gradle.kts", "android/settings.gradle.kts",
                     "ios/Runner.xcodeproj/project.pbxproj", ".github/workflows/release.yml"):
            with self.subTest(path=path):
                self.assertNotIn("crashlytics", read(path).lower())
        self.assertNotIn("GoogleService-Info.plist in Resources",
                         read("ios/Runner.xcodeproj/project.pbxproj"))

if __name__ == "__main__":
    unittest.main()
