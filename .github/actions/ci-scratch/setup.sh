#!/usr/bin/env bash
set -euo pipefail
umask 077
case "$RUNNER_NAME" in
  lxc209|lxc209-media) volume=/dev/mapper/ci_nvme512-vm--209--disk--0 ;;
  runner-216|runner-216-ahs) volume=/dev/mapper/ci_nvme512-vm--216--disk--0 ;;
  *) echo "Unsupported runner name" >&2; exit 1 ;;
esac
mount=/mnt/ci-scratch
root="$mount/$RUNNER_NAME"
test "$(findmnt -n -M "$mount" -o SOURCE)" = "$volume"
test "$(findmnt -n -M "$mount" -o FSTYPE)" = ext4
test "$(findmnt -n -M "$mount" -o OPTIONS | cut -d, -f1)" = rw
for p in "$root" "$root/cache" "$root/build" "$root/tmp"; do
  test -d "$p"
  test ! -L "$p"
  test "$(realpath -e "$p")" = "$p"
  test "$(stat -c %u "$p")" = "$(id -u)"
  test "$(stat -c %a "$p")" = 700
done
for n in "$GITHUB_REPOSITORY_ID" "$GITHUB_RUN_ID" "$GITHUB_RUN_ATTEMPT"; do
  [[ "$n" =~ ^[0-9]+$ ]]
done
[[ "$GITHUB_JOB" =~ ^[a-zA-Z0-9_-]+$ ]]
test -n "$GITHUB_ENV"
test -f "$GITHUB_ENV"
test ! -L "$GITHUB_ENV"
test -w "$GITHUB_ENV"
# Refuse new jobs when usable scratch space falls below 8 GiB.
free_kib=$(df -Pk "$root" | awk 'NR==2 {print $4}')
[[ "$free_kib" =~ ^[0-9]+$ ]]
(( free_kib >= 8388608 ))
cache="$root/cache/$GITHUB_REPOSITORY_ID"
if ! test -e "$cache"; then mkdir -m 700 -- "$cache" || test -d "$cache"; fi
test -d "$cache"
test ! -L "$cache"
test "$(realpath -e "$cache")" = "$cache"
test "$(stat -c %u "$cache")" = "$(id -u)"
test "$(stat -c %a "$cache")" = 700
prefix="$GITHUB_REPOSITORY_ID.$GITHUB_RUN_ID.$GITHUB_RUN_ATTEMPT.$GITHUB_JOB"
build=$(mktemp -d "$root/build/$prefix.XXXXXXXX")
tmp=$(mktemp -d "$root/tmp/$prefix.XXXXXXXX")
printf '%s\n' \
  "CI_SCRATCH_ROOT=$root" "CI_SCRATCH_BUILD=$build" "CI_SCRATCH_CACHE=$cache" \
  "XDG_CACHE_HOME=$cache/xdg" "NPM_CONFIG_CACHE=$cache/npm" \
  "GRADLE_USER_HOME=$cache/gradle" "PUB_CACHE=$cache/pub" \
  "TMPDIR=$tmp" "TMP=$tmp" "TEMP=$tmp" >> "$GITHUB_ENV"
echo "CI scratch ready: $RUNNER_NAME"
