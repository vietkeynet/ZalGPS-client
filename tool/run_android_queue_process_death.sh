#!/usr/bin/env bash
# Requires the already-booted fresh GitHub-hosted emulator from the queue gate.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
cd "$(dirname "$0")/.."
adb="${ANDROID_HOME:?}/platform-tools/adb"
serial=emulator-5554
out="${RUNNER_TEMP:?}/zalgps-queue-evidence"
package=org.traccar.client
class=org.traccar.client.PositionQueueProcessDeathTest
runner="$package.test/androidx.test.runner.AndroidJUnitRunner"
[[ "${GITHUB_REPOSITORY_ID:-}" == 1482336739 ]]
[[ "${GITHUB_EVENT_NAME:-}" == workflow_dispatch ]]
[[ "${GITHUB_REF:-}" == refs/heads/feat/parallel-p1-p3 ]]
[[ "$#" == 0 ]]
stage_test=stageCommittedQueueAndHold
recover_test=recoverCommittedQueueInNewProcess
prefix=queue-process-death
verify_flag=--queue-process-death
assert_offline_emulator() {
  [[ "$("$adb" devices | awk 'NR>1 && NF {print $1}')" == "$serial" ]]
  [[ "$("$adb" -s "$serial" shell getprop ro.kernel.qemu | tr -d '\r')" == 1 ]]
  [[ "$("$adb" -s "$serial" shell settings get global airplane_mode_on | tr -d '\r')" == 1 ]]
  [[ "$("$adb" -s "$serial" shell settings get global wifi_on | tr -d '\r')" == 0 ]]
}
assert_offline_emulator
nonce="$(python3 -c 'import uuid; print(uuid.uuid4().hex)')"
mkdir -p "$out"
marker="files/test-queue-death-$nonce.ready"
# Stage the chosen synthetic scenario and wait for an explicit kill.
timeout 150 "$adb" -s "$serial" shell am instrument -w -r \
  -e class "$class#$stage_test" -e queueNonce "$nonce" -e queuePhase stage \
  "$runner" >"$out/$prefix-stage.txt" 2>&1 &
stage_pid=$!
cleanup() {
  kill "$stage_pid" 2>/dev/null || true
}
trap cleanup EXIT
deadline=$((SECONDS + 60))
old_pid=
until [[ "$old_pid" =~ ^[1-9][0-9]*$ ]]; do
  if ! kill -0 "$stage_pid" 2>/dev/null || (( SECONDS >= deadline )); then
    cat "$out/$prefix-stage.txt" >&2
    echo "Stage did not reach durable readiness" >&2
    exit 1
  fi
  old_pid="$("$adb" -s "$serial" shell run-as "$package" cat "$marker" 2>/dev/null | tr -d '\r' || true)"
  sleep 1
done
# Confirm the stage process is still alive before forcing it to stop.
"$adb" -s "$serial" shell pidof "$package" | tr -d '\r' | tr ' ' '\n' | grep -Fx "$old_pid"
printf 'staged_pid=%s\n' "$old_pid" | tee "$out/$prefix-host.txt"
assert_offline_emulator
"$adb" -s "$serial" shell am force-stop "$package"
deadline=$((SECONDS + 20))
while "$adb" -s "$serial" shell pidof "$package" >/dev/null 2>&1; do
  (( SECONDS < deadline )) || { echo "Process did not stop" >&2; exit 1; }
  sleep 1
done
echo 'stage_process_stopped=true' | tee -a "$out/$prefix-host.txt"
# The stage invocation is intentionally interrupted. Never count it as a pass.
deadline=$((SECONDS + 15))
while kill -0 "$stage_pid" 2>/dev/null; do
  (( SECONDS < deadline )) || { echo "Stage instrumentation did not exit" >&2; exit 1; }
  sleep 1
done
wait "$stage_pid" || true
assert_offline_emulator
timeout 90 "$adb" -s "$serial" shell am instrument -w -r \
  -e class "$class#$recover_test" -e queueNonce "$nonce" -e queuePhase recover \
  "$runner" | tee "$out/$prefix-recover.txt"
python3 tool/verify_android_journal_result.py "$out/$prefix-recover.txt" \
  "$verify_flag"
echo "queue_process_death=PASS"
