#!/usr/bin/env bash
# Retry only explicit Maven Central rate-limiting during dependency resolution.
# All compiler errors, ambiguous failures and other HTTP errors stay fatal.
set -euo pipefail
[[ "$#" == 1 && -d "$1" ]]
out="$1"
for attempt in 1 2 3; do
  log="$out/build-attempt-$attempt.log"
  printf 'debug_build_attempt=%s\n' "$attempt"
  if flutter build apk --debug 2>&1 | tee "$log"; then
    exit 0
  fi
  if ! grep -Fq 'Could not resolve all artifacts' "$log" ||
     ! grep -Eiq "Could not GET 'https://repo\.maven\.apache\.org/[^']+'\. Received status code 429 from server" "$log" ||
     grep -Eiq '(^|[[:space:]])(Error:|e:|Compilation failed|No space left on device)' "$log"; then
    echo 'Non-retryable or ambiguous debug build failure' >&2
    exit 1
  fi
  if [[ "$attempt" == 3 ]]; then
    echo 'Maven Central retry budget exhausted' >&2
    exit 1
  fi
  delay=$((attempt * 30))
  printf 'Maven Central rate limit; backoff_seconds=%s\n' "$delay"
  sleep "$delay"
done
exit 1
