#!/usr/bin/env bash
# Read-only bridge to immutable historical artifacts, not a source migration.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
[[ "${GITHUB_REPOSITORY_ID:-}" == 1482336739 ]]
[[ "${GITHUB_EVENT_NAME:-}" == workflow_dispatch ]]
[[ "${GITHUB_REF:-}" == refs/heads/feat/parallel-p1-p3 ]]
[[ "$#" == 0 ]]
cd "$(dirname "$0")/.."
old=minhtuancn/traccar-client
out="${RUNNER_TEMP:?}/zalgps-upgrade-evidence"
input="$RUNNER_TEMP/zalgps-upgrade-input"
mkdir -p "$out" "$input"
trap 'printf "legacy_input_fetch=FAIL line=%s exit=%s\n" "$LINENO" "$?" >&2' ERR
# An inaccessible historical artifact is a blocker, not permission to
# substitute an APK, use another token, or publish the old release.
gh api repos/"$old" --jq '{id,private,full_name}' > "$out/legacy-repository.json"
python3 -B - "$out/legacy-repository.json" <<'PY'
import json,sys
v=json.load(open(sys.argv[1]))
assert v=={"id":1373792897,"private":False,"full_name":"minhtuancn/traccar-client"}
PY
fetch() {
  local folder="$1" run="$2" sha="$3" attempt="$4" artifact="$5" name="$6"
  gh run view "$run" -R "$old" --json headSha,conclusion,attempt,status > "$out/$folder-run.json"
  gh api "repos/$old/actions/runs/$run/artifacts" > "$out/$folder-artifacts.json"
  python3 -B - "$out/$folder-run.json" "$out/$folder-artifacts.json" "$sha" "$attempt" "$artifact" "$name" <<'PY'
import json,sys
r=json.load(open(sys.argv[1]))
assert r=={"headSha":sys.argv[3],"attempt":int(sys.argv[4]),"status":"completed","conclusion":"success"}
items=[a for a in json.load(open(sys.argv[2]))["artifacts"] if a["name"]==sys.argv[6] and a["expired"] is False]
assert len(items)==1 and items[0]["id"]==int(sys.argv[5])
PY
  mkdir -p "$input/$folder"
  gh run download "$run" -R "$old" -n "$name" -D "$input/$folder"
}
fetch beta7 46442341700 07378f162eaab22deb63000ea4786056f2f84574 1 15390039790 zalgps-10.2.0-beta.7
fetch beta8 46994517131 01bf2aa6ce35c1bc6c7a4fbc4b2b680c2bfbe762 2 15697069693 zalgps-10.2.0-beta.8
PYTHONDONTWRITEBYTECODE=1 python3 - "$input" "$out" <<'PY'
import hashlib,sys,json
from pathlib import Path
sys.path.insert(0,"tool")
from run_android_signed_upgrade import BETA8_PAIR
root,out=map(Path,sys.argv[1:])
rows=[]
for folder,name,size,code,digest in BETA8_PAIR:
    p=root/folder/name
    assert p.is_file() and not p.is_symlink() and p.stat().st_size==size
    with p.open("rb") as f:
        observed=hashlib.file_digest(f,"sha256").hexdigest()
    assert observed==digest
    rows.append({"name":name,"size":size,"version_code":code,"sha256":observed})
(out/"legacy-input-checksums.json").write_text(json.dumps(rows,indent=2)+"\n")
PY
echo 'legacy_input_fetch=PASS' >> "$out/preflight.txt"
