"""Fail-closed, read-only source gate for the independent ZalGPS Android line.

This is a source consistency check, not an APK/signature, Firebase service,
license entitlement, runtime, or release authorization check. Never prints
credential/config contents. The approved new public signer digest is supplied
by the release owner after key custody has been verified.
"""
import argparse
import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path

APPLICATION_ID = "net.go7s.zalgps"
FIRST_VERSION = "1.0.0-beta.1+1"
LEGACY_SIGNER = "1779fcc58da759bb71b1b65995039fa1cab6205361d53095005565e8dc52367f"
ANDROID = "{http://schemas.android.com/apk/res/android}"


def inspect(root, certificate):
    errors = []
    def read(name):
        try:
            return (root / name).read_text(encoding="utf-8")
        except (OSError, UnicodeError):
            errors.append(f"Missing or unreadable: {name}")
            return ""
    def require(condition, message):
        if not condition:
            errors.append(message)

    require(bool(re.fullmatch(r"[a-f0-9]{64}", certificate or ""))
            and certificate != LEGACY_SIGNER
            and certificate != "0" * 64,
            "Approved new public certificate fingerprint is required")
    gradle = read("android/app/build.gradle.kts")
    require(re.findall(r'^\s*applicationId\s*=\s*"([^"]+)"\s*$', gradle, re.M)
            == [APPLICATION_ID], "Android applicationId is not the new identity")
    pubspec = read("pubspec.yaml")
    require(re.findall(r"^version:\s*(\S+)\s*$", pubspec, re.M)
            == [FIRST_VERSION], "First new-line version must be 1.0.0-beta.1+1")
    try:
        cfg = json.loads(read("android/app/google-services.json"))
        clients = cfg["client"]
        matches = [x for x in clients if
                   x["client_info"]["android_client_info"]["package_name"] == APPLICATION_ID]
        require(len(matches) == 1 and bool(matches[0]["client_info"]["mobilesdk_app_id"]),
                "Firebase configuration lacks a unique registered new Android app")
        if len(matches) == 1:
            # A new JSON registration alone is insufficient: Flutter may still
            # initialize the old Android app through generated FirebaseOptions.
            project = cfg["project_info"]
            options = read("lib/firebase_options.dart")
            block = re.findall(
                r"^\s*static const FirebaseOptions android = FirebaseOptions\(\s*(.*?)^\s*\);",
                options, re.M | re.S)
            expected = {
                "appId": matches[0]["client_info"]["mobilesdk_app_id"],
                "projectId": project["project_id"],
                "messagingSenderId": project["project_number"],
            }
            for field, value in expected.items():
                literals = re.findall(
                    rf"^\s*{field}:\s*['\"]([^'\"]+)['\"]\s*,\s*$",
                    block[0], re.M) if len(block) == 1 else []
                require(isinstance(value, str) and bool(value) and literals == [value],
                        f"Firebase Android options mismatch: {field}")
    except (ValueError, KeyError, TypeError, IndexError):
        errors.append("Firebase Android configuration invalid")
    try:
        manifest = ET.fromstring(read("android/app/src/main/AndroidManifest.xml"))
        schemes = {x.get(ANDROID + "scheme") for x in manifest.findall(".//data")}
        require(APPLICATION_ID in schemes and "org.traccar.client" not in schemes,
                "Android custom deep-link scheme not migrated")
        providers = [x for x in manifest.findall(".//provider")
                     if x.get(ANDROID + "name", "").endswith(".UpdateFileProvider")]
        require(len(providers) == 1 and
                providers[0].get(ANDROID + "authorities") == '${applicationId}.updates'
                and providers[0].get(ANDROID + "exported") == "false",
                "Updater FileProvider authority or visibility invalid")
        # A legacy package-bound license must not silently ship in the new app.
        require(not any(x.get(ANDROID + "name") ==
                        "com.transistorsoft.locationmanager.license"
                        for x in manifest.findall(".//meta-data")),
                "Legacy background-location license requires explicit dependency/entitlement review")
    except ET.ParseError:
        errors.append("Android manifest invalid")
    for name in ("lib/configuration_import.dart", "lib/main.dart"):
        data = read(name)
        require(APPLICATION_ID in data and "org.traccar.client" not in data,
                f"Deep-link consumer not migrated: {name}")
    for name in ("lib/update_manifest.dart",
                 "android/app/src/main/kotlin/org/traccar/client/UpdateInstaller.kt",
                 "tool/generate_update_manifest.py", "tool/verify_release_metadata.py"):
        data = read(name)
        require(LEGACY_SIGNER not in data, f"Legacy signer remains: {name}")
        if name.endswith(("update_manifest.dart", "UpdateInstaller.kt", "verify_release_metadata.py")):
            require(bool(certificate) and certificate in data,
                    f"New public signer pin not present: {name}")
        if not name.endswith("verify_release_metadata.py"):
            require(APPLICATION_ID in data, f"New app identity not present: {name}")
    return errors


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root", type=Path, default=Path("."))
    p.add_argument("--certificate", default="", help="approved public SHA256, never a secret")
    args = p.parse_args()
    errors = inspect(args.root, args.certificate)
    if errors:
        for error in errors:
            print("BLOCKED: " + error)
        p.exit(1, "NEW_PRODUCT_IDENTITY=BLOCKED\n")
    print("NEW_PRODUCT_IDENTITY_SOURCE=PASS (runtime/signing gates remain)")


if __name__ == "__main__":
    main()
