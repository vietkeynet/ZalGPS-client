"""Offline validation of the artifact-only public release catalog.

The caller must obtain the expected digest/build from independently accepted
private CI evidence and verify the APK signature using apksigner separately.
No networking, publishing, signing, or source commit disclosure.
"""
import argparse
import json
import re
from pathlib import Path

from verify_release_metadata import CERTIFICATE, sha256

REPOSITORY = "vietkeynet/ZalGPS-releases"
MAX_APK = 200 * 1024 * 1024


def verify(release, directory, version, build, digest):
    if not isinstance(version, str) or not re.fullmatch(r"\d+\.\d+\.\d+-beta\.\d+", version):
        raise ValueError("Invalid expected beta version")
    if type(build) is not int or not 0 < build <= 2100000000:
        raise ValueError("Invalid expected build")
    if not isinstance(digest, str) or not re.fullmatch(r"[a-f0-9]{64}", digest):
        raise ValueError("Invalid expected digest")
    tag = f"v{version}"
    if (not isinstance(release, dict) or release.get("tag_name") != tag
            or release.get("prerelease") is not True
            or type(release.get("draft")) is not bool):
        raise ValueError("Unexpected release identity")
    if not release["draft"] and not isinstance(release.get("published_at"), str):
        raise ValueError("Missing published timestamp")
    name = f"zalgps-{version}.apk"
    checksum_name = name + ".sha256"
    metadata_name = f"zalgps-{version}.update.json"
    names = {name, checksum_name, metadata_name}
    assets = release.get("assets")
    if (not isinstance(assets, list) or len(assets) != 3
            or any(not isinstance(a, dict) for a in assets)
            or {a.get("name") for a in assets} != names):
        raise ValueError("Release must contain only the three expected assets")
    prefix = f"https://github.com/{REPOSITORY}/releases/download/{tag}/"
    limits = {name: MAX_APK, checksum_name: 512, metadata_name: 8192}
    for asset in assets:
        filename = asset["name"]
        path = directory / filename
        if path.is_symlink() or not path.is_file():
            raise ValueError("Asset is not a regular file")
        size = path.stat().st_size
        if (type(asset.get("size")) is not int or asset["size"] != size
                or not 0 < size <= limits[filename]
                or asset.get("browser_download_url") != prefix + filename
                or asset.get("digest") != "sha256:" + sha256(path)):
            raise ValueError("Asset size, URL or digest mismatch")
    apk = directory / name
    if sha256(apk) != digest:
        raise ValueError("APK differs from accepted private evidence")
    if (directory / checksum_name).read_text(encoding="ascii").strip() != f"{digest}  {name}":
        raise ValueError("Checksum file mismatch")
    metadata = json.loads((directory / metadata_name).read_text(encoding="utf-8"))
    expected = {
        "schema": 1,
        "applicationId": "org.traccar.client",
        "certificateSha256": CERTIFICATE,
        "version": version,
        "versionCode": build,
        "apkUrl": prefix + name,
        "sha256": digest,
        "size": apk.stat().st_size,
    }
    if (not isinstance(metadata, dict) or metadata != expected
            or any(type(metadata[k]) is not type(v) for k, v in expected.items())):
        raise ValueError("Update manifest mismatch")
    return {"repository": REPOSITORY, "version": version, "build": build,
            "sha256": digest, "draft": release["draft"],
            "signature": "REQUIRES_INDEPENDENT_APKSIGNER"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--version", required=True)
    parser.add_argument("--build", type=int, required=True)
    parser.add_argument("--sha256", required=True)
    args = parser.parse_args()
    try:
        result = verify(json.loads(args.release.read_text()), args.directory,
                        args.version, args.build, args.sha256)
    except (ValueError, OSError, TypeError, KeyError) as error:
        parser.exit(1, f"Release catalog verification failed: {error}\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
