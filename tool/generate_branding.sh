#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Render zalgps_icon.svg and adaptive artwork deterministically; replaces the
# former flutter_launcher_icons wrapper, which left legacy resources in APKs.
python3 "$ROOT/tool/generate_branding.py"
