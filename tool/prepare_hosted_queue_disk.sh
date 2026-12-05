#!/usr/bin/env bash
# Disposable GitHub-hosted Linux runner ONLY, never LXC or a physical device.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
[[ "${GITHUB_REPOSITORY_ID:-}" == 1482336739 ]]
[[ "${GITHUB_EVENT_NAME:-}" == workflow_dispatch ]]
[[ "${GITHUB_REF:-}" == refs/heads/feat/parallel-p1-p3 ]]
[[ "${RUNNER_OS:-}" == Linux ]]
[[ "$#" == 1 && "$1" =~ ^(before-build|before-emulator)$ ]]
sdk="${ANDROID_HOME:?}"
out="${RUNNER_TEMP:?}/zalgps-queue-evidence"
mkdir -p "$out"
exec > >(tee -a "$out/disk-space.log") 2>&1
echo "stage=$1"
df -h "$sdk" "$RUNNER_TEMP" "$GITHUB_WORKSPACE"
free_kib() { df -Pk "$1" | awk 'NR==2 {print $4}'; }
# Conservative minimums, not predictions of actual peak use.
# Build and emulator now use separate disposable runners. Compile already
# succeeded with the previous unmodified hosted runner; 12 GiB is a
# conservative starting gate, not a guarantee of peak consumption.
need=$((12 * 1024 * 1024))
[[ "$1" != before-emulator ]] || need=$((15 * 1024 * 1024))
enough() {
  (( $(free_kib "$sdk") >= need && $(free_kib "$RUNNER_TEMP") >= need && $(free_kib "$GITHUB_WORKSPACE") >= need ))
}
# Only explicitly named unrelated preinstalled language toolchains.
# Never remove checkout, build output, Gradle, Java, Flutter, Android SDK,
# Docker, runner binaries, or anything on another filesystem.
for path in /usr/share/dotnet /opt/ghc /usr/local/share/boost /usr/local/lib/ghc; do
  if enough; then break; fi
  if [[ -d "$path" && ! -L "$path" && "$(realpath "$path")" == "$path" ]]; then
    echo "Reclaiming unused hosted toolchain: $path"
    sudo du -sh "$path"
    sudo rm -rf --one-file-system -- "$path"
    df -h "$sdk" "$RUNNER_TEMP" "$GITHUB_WORKSPACE"
  fi
done
if ! enough; then
  echo "Insufficient hosted runner space for $1 (minimum KiB=$need)" >&2
  exit 1
fi
echo "disk_preflight_$1=PASS"
