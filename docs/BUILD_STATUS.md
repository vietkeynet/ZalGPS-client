# Build verification status

This file tracks verification evidence for the resilient Android tracking fork.

## Beta.6 signed candidate — verified 2026-11-29

| Item | Evidence | Status |
| --- | --- | --- |
| Version | 10.2.0-beta.6+164 | VERIFIED |
| Exact source | 269c08a70b63708bff1d0e04e456a16b8515777c | VERIFIED |
| Signed workflow | [46209498063](https://github.com/minhtuancn/traccar-client/actions/runs/46209498063) | PASS |
| Android debug and Analyze | [Build](https://github.com/minhtuancn/traccar-client/actions/runs/46209502591), [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46209502577) | PASS |
| Backend and release tools | 33/33 and 10/10, signed workflow regression steps green | PASS |
| APK signature | CI apksigner v2 true, pinned certificate matched beta.3–5 | PASS (CI) |
| Artifact verification | Full APK downloaded; checksum, release metadata, all three asset digests and generated manifest binding matched | PASS |
| Provisioning | Public HTTPS readiness true | PASS |
| Physical Android upgrade and in-app installer | No new on-device evidence | NOT VERIFIED |
| Distribution | [Authorized draft](https://github.com/minhtuancn/traccar-client/releases/tag/untagged-42f335aef78476a450b1), not published | PENDING |

APK: `zalgps-10.2.0-beta.6.apk` (70,902,202 bytes), SHA-256 `331b9b5fdae9b93d40475e87e2007774f4e7245f8ed9edbfc94288e69121124e`. Certificate SHA-256 `1779fcc58da759bb71b1b65995039fa1cab6205361d53095005565e8dc52367f` (CI evidence; no independent local apksigner). The manifest versionCode 164, package, URL, size and checksum match the candidate. Keep this exact draft immutable; do not rebuild merely for docs. Beta.5 remains available and unchanged. P2 is reference-only, no new live API. Manual same-key installation on an authorized test phone is the next physical gate; a draft is intentionally not discoverable via the published-beta check. Actual in-app upgrade needs a separate approved newer artifact/test channel.

## Prior beta.5 — verified 2026-11-28

| Item | Evidence | Status |
| --- | --- | --- |
| Candidate | 10.2.0-beta.5+163; beta/10.2.0-beta.5 | VERIFIED |
| APK source commit | 62c6a691a593404cfa2e122c1c07c1be1c2371f3 | VERIFIED |
| Pinned SDK | 528bb32a22e2fbc067bb7b91c9cc8a18dbebf423 | VERIFIED |
| Signed beta CI | [46005439328](https://github.com/minhtuancn/traccar-client/actions/runs/46005439328) | PASS |
| Android build | [46005439408](https://github.com/minhtuancn/traccar-client/actions/runs/46005439408) | PASS |
| Main Flutter Analyze | [46005439339](https://github.com/minhtuancn/traccar-client/actions/runs/46005439339) | PASS |
| Registration UI fix | [PR #6](https://github.com/minhtuancn/traccar-client/pull/6) merged | VERIFIED |
| Backend tests | 17/17 | PASS |
| Production provisioning | HTTPS readiness true; Traccar, MySQL and provisioning services active; SQLite quick_check ok | VERIFIED |
| New enrollment and existing-device linking on physical phone | No completed records in provisioning SQLite at the 2026-11-28 read-only check; manual dashboard registration is a separate path | NOT VERIFIED |
| Public release | beta.5 draft; beta.3 latest public signed beta | PENDING |

APK: `zalgps-10.2.0-beta.5.apk` (70,819,738 bytes). SHA-256:
```
24f9e58a1df651f7d0213dbeada1ea51d02eb35b5d9ad4fed4f44525ffe7f951
```
The downloaded checksum asset, GitHub asset digest and release metadata matched. The CI signing certificate SHA-256 matches beta.3:
```
1779fcc58da759bb71b1b65995039fa1cab6205361d53095005565e8dc52367f
```
These are artifact verification results, not evidence of successful on-device installation or GPS delivery.

P0 recheck (2026-11-28): downloaded the full signed draft APK to shared storage and ran `sha256sum -c` successfully (70,819,738 bytes). Main documentation commit `75d9f77` passed [Build](https://github.com/minhtuancn/traccar-client/actions/runs/46097343449) and [Flutter Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46097343440). Runtime source is unchanged from the candidate. Public health/readiness returned HTTP 200 with TLS verification successful; an invalid activation request returned HTTP 400. SQLite integrity remained OK and completed new enrollments/links were both zero. No connected Android test runner was available on the development host. At that checkpoint P0 physical evidence remained pending. The later approved parallel-development direction permits P1–P3 development but not promotion before acceptance.

## SDK stack

The full SDK enhancement stack is merged to `minhtuancn/traccar-client-sdk` `main`:

- Fresh-position Heartbeat — merged from SDK PR #1.
- Adaptive Tracking Profiles — merged from SDK PR #2.
- Smart Offline / Batch Sync — merged from SDK PR #3.
- Sync Status Telemetry — merged from SDK PR #4 after CI success.

SDK automated verification covers Kotlin Multiplatform core checks and the Flutter wrapper.

## Client integration

The complete client stack is merged to `minhtuancn/traccar-client` `main`:

- Managed-device/watchdog foundation — client PR #1.
- Enhanced SDK integration — client PR #2.
- Queue telemetry and Android build-toolchain compatibility — client PR #3.

## App repository CI

The client repository now owns its Android build and beta publishing workflows.

### Build workflow

`.github/workflows/build.yml`

Runs for `main`, `beta/**`, pull requests, and manual dispatch. Successful gates include:

1. recursive submodule checkout;
2. pinned SDK core verification;
3. `flutter pub get`;
4. `flutter analyze`;
5. `flutter test`;
6. `flutter build apk --debug`;
7. APK rename + SHA-256 generation;
8. artifact upload.

Initial verified run after enabling the workflow:

- Run: `35213462873`
- Result: **success**
- Source: `beta/10.2.0-beta.1`

### Beta Release workflow

`.github/workflows/beta-release.yml`

Runs for `beta/**` and manual dispatch. It performs all SDK/app verification, builds the beta APK, generates its checksum, uploads the CI artifact, and stages a signed GitHub draft pre-release for the beta version. Public promotion requires physical-device acceptance.

Initial verified run:

- Run: `35213462878`
- Result: **success**
- Tag: `v10.2.0-beta.1`
- Pre-release: `Traccar Client 10.2.0-beta.1`

The release workflow generates run ID, source commit, APK size, and APK SHA-256. A beta.4 duplicate draft build exposed a release-notes/asset mismatch that was corrected. Always cross-check release metadata, downloaded checksum and asset digest; avoid multiple builds for the same candidate.

## Production release isolation

`.github/workflows/release.yml` remains the production Android/iOS publishing workflow. Its tag filter now explicitly excludes tags containing `-`, so beta/RC tags such as `v10.2.0-beta.1` do not trigger Google Play production or App Store publishing.

Production checkout also initializes the SDK git submodule recursively.

## Signing status

Beta.1 and beta.2 used debug signing. Starting with beta.3, release APKs use the dedicated ZalGps signing key via protected CI secrets; beta.5 CI checks the certificate against the public beta.3 certificate. In-place upgrades from the same signed package are expected, subject to real-device verification. Never uninstall a tracked production device or clear its queue merely to resolve a signing conflict.

## Remaining physical-device validation

Automated build/test gates are complete. Physical-device validation remains required before calling the project production-complete:

- reboot and ordinary process/service recovery;
- explicit Stop remaining stopped across watchdog ticks and reboot;
- stationary fresh-heartbeat behavior;
- adaptive Driving/Walking/Stationary/Charging/Battery Saver transitions;
- prolonged Offline/Batch/Instant queue behavior and retry/backoff;
- queue depth and last-success telemetry matching actual delivery behavior;
- target OEM battery-management/Doze behavior.

### P0 follow-up — 2026-11-28

Operator reports active use on two physical Samsung Android phones and successful access to history after troubleshooting report permissions. The exact APK versions, upgrade preservation, tracking duration and Stop/reboot behavior remain unverified. A read-only provisioning check confirms one completed new-device API enrollment, zero completed existing-device links, SQLite integrity OK, all three services active and public readiness true. No personal identifiers or location history were collected. P0 remains open pending the remaining device acceptance checks.

### P0 follow-up — mixed-version field use

Operator confirms one Samsung phone runs beta.4 and one runs beta.5; history is viewable for both in Traccar Manager. This establishes operator-reported real-device GPS/history functionality for beta.5 alongside beta.4. It does not yet establish an in-place beta.4 to beta.5 upgrade, preserved identity/configuration/queue, successful existing-ID linking, explicit Stop/reboot behavior or long-running battery performance. No personal device identifiers or locations recorded.

### P0 follow-up — isolated HTTP acceptance

Added `provisioning/test_http.py`: six integration tests using the real HTTP handler on loopback, a temporary SQLite database and a fake Traccar upstream. All 23 provisioning tests passed locally (17 previous + 6 HTTP). Coverage includes restart-safe retries for new and linked devices, no duplicate creation, wrong-ID and wrong-installation rejection, expired codes, upstream failure and readiness. No production records, credentials or devices were used; the signed beta.5 runtime remains unchanged. Physical-device upgrade, link and Stop/reboot/queue acceptance remain open.

### P0 release-integrity tooling

Added read-only release verification and five regression tests (nine total including signer tests). Executed against the downloaded beta.5 APK, checksum and actual GitHub API release metadata: PASS. Added future-release draft collision guard and metadata verification to main CI; the existing beta.5 branch/artifact is unchanged. CI for the workflow changes must be checked separately.

### P0 final automated acceptance recheck

Main runtime source and SDK pin remain identical to signed beta.5 source `62c6a69`. Main CI for `dc4411f` passed [Build](https://github.com/minhtuancn/traccar-client/actions/runs/46145621255) and [Flutter Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46145621249), including the 23 provisioning and nine release-tool tests. Extracted the actual release workflow shell blocks and tested both collision guards with mocked GitHub CLI: existing draft rejected, unused version accepted, API failure stops execution; draft creation was mocked, not performed. The exact staged verifier passed using the real beta.5 metadata and downloaded APK. Original signed release CI remains successful; draft unchanged. A future signed build with the revised workflow is not yet exercised end-to-end. Production readiness and SQLite integrity remained OK; one completed enrollment, zero completed links. Automated acceptance is PASS; physical upgrade, existing-ID link, reboot/Stop and queue gates remain pending. No production mutations.

### P0 field acceptance — upgrade confirmed (2026-11-28)

Operator confirms the remaining Samsung phone was upgraded from beta.4 to beta.5 and is operating normally; both phones now run beta.5. This confirms a successful functional upgrade on a physical device. Explicit checks of unchanged ID, configuration, queued positions and no data clearing were not separately reported. Live backend recheck: all three services active, SQLite integrity OK, readiness true, one completed new enrollment and zero completed existing-device links. Remaining physical gates: identity/queue preservation, existing-ID link if applicable, reboot recovery and explicit Stop persistence. Keep the tested APK unchanged; no production mutations performed.

## Post-beta.6 development (not in the immutable candidate)

PR #7 at ee6a103 passed Android Build 46224132664 and Analyze 46224132666, including the added MethodChannel and release-asset tests. Commit 8c04d77 changes runtime diagnostics after the signed beta.6 candidate: serializes clearing logs with refresh, shows a stale warning after a slow native operation, localizes diagnostic labels in English/Vietnamese, and tests exclusive access. The warning does not cancel a hung native request or launch overlapping calls. New CI and physical UI acceptance are required. The existing beta.6 APK is unchanged and does not include this fix; do not publish a replacement under its version or attribute post-candidate results to it. Any later runtime release must increment the version/build and undergo its own acceptance.

Post-beta.6 CI at 35022bb: 52/53 Flutter tests passed; legacy source assertion
expected English labels inline after localization. caf63fd updates the regression
to verify localized keys, actual telemetry fields and both translations, and
rejects missing/malformed native telemetry instead of reporting an invented
zero queue. New Flutter/native CI pending. These changes are not in beta.6.

Exact-SHA PR #7 at 2ff1ea4: Android Build 46251042318 and Analyze
46251042360 both passed. The earlier SQLDelight dependency resolution failure
at 0b13267 passed on run 46246163819 attempt 2 without changing the SDK pin.
Post-candidate reference transaction tests at 91d9a4e: 16/16 tool tests
including six new synthetic SQLite transaction tests passed locally; latest
hosted CI still required. No live apply or Android atomicity claim.

### P2 isolated Android journal checkpoint (2026-11-30)

PR #7 exact head `b1995abb3345c3597e14fbb6ce19fda576dddbb1` passed
[Android Build](https://github.com/minhtuancn/traccar-client/actions/runs/46328981182)
and [Flutter Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46328981277).
The Build workflow compiles Android instrumentation tests but does not execute
them on a device/emulator. Treat compilation, Dart tests and Python tests as
separate from native journal execution, process-death recovery and physical
acceptance. The recovery classifier is read-only; targetObserved is not an ACK.
The beta.6 signed draft is unchanged. No live configuration apply or network
endpoint is enabled.

### P2 emulator execution gate

Exact head 5ab6d057e06fe68409339769b63697598d38b631 passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46340724607)
and [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46340724581).
The next Build workflow adds a fresh API 35 hosted emulator and runs only the
six isolated journal instrumentation tests. Raw output is retained and checked
for every expected test, failures, skips, missing results and runner completion.
This new execution gate is pending its first successful hosted run. It is not
process-death, SDK application or physical-device acceptance. No signed
candidate, live tracking, enrollment or server settings are changed.

First emulator attempt at 120ce5e: [run 46341862859](https://github.com/minhtuancn/traccar-client/actions/runs/46341862859)
passed SDK/Flutter/debug APK and instrumentation compilation, but exited 127
before starting the emulator because adb was unavailable on PATH. Install
platform-tools explicitly using the selected SDK, resolve absolute adb and
avdmanager paths, and retain setup logs even if boot never starts.
No native journal execution evidence was produced by the failed run.

Second emulator attempt at b2ab4c8: [run 46352414333](https://github.com/minhtuancn/traccar-client/actions/runs/46352414333)
installed platform-tools and API 35 image successfully. Retained emulator log
reports Unknown AVD name and missing AVD ini; the adb wait then timed out (124).
Use one explicit temporary AVD home for legacy avdmanager and modern emulator,
an explicit Pixel hardware profile/path, and verify ini/config and emulator
AVD listing before starting. Check process liveness and report emulator logs
on boot failure rather than waiting on an exited emulator.
No instrumentation tests executed yet.

### P2.5 Android journal execution — PASS (2026-11-30)

Exact head e905a32056f594295d87da043ed8d5cd7bf5c1e6 passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46354395715)
and [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46354395749).
Downloaded the journal evidence artifact and independently reran the transcript
verifier: all six expected native tests started and passed; runner summary
OK (6 tests), final instrumentation code -1. This confirms isolated native
SQLite journal behavior on an API 35 emulator, not actual tracker apply or
physical-device acceptance. Process-death harness is the next test increment,
not yet verified. The signed beta.6 draft remains unchanged.

### P2.6 process termination — PASS (2026-11-30)

Exact head b361afff829b4d6fde18686bd88d24aa4ec4d2c0 passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46358781344)
and [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46358781489).
Downloaded artifact independently verifies six baseline tests and one exact
recovery test. Host evidence staged_pid=3262, stage_process_stopped=true;
the stage runner was deliberately interrupted (Process crashed, code 0).
The new process verified the committed synthetic journal (OK (1 test), -1).
This is post-commit process termination only; no mid-commit/power-loss,
live SDK apply, actual tracking or physical-device acceptance is established.

### P2.7 local write-owner checkpoint (2026-11-30)

Exact head 22bbaf333418d63089920eccc12143821d7fe1fc passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46360443413)
and [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46360443374),
including Flutter tests and both native journal/recovery gates.
The next increment shares the owner with existing Start/Stop calls in the
main isolate: Start rejects busy requests, Stop bypasses the write FIFO,
and an in-flight Start interrupted by Stop reasserts the same Stop before
releasing ownership. This is NOT native cancellation, cross-isolate locking
or proof of zero post-Stop locations. Existing requestPosition, native
watchdog and background push paths remain outside this gate.
New tests require hosted CI; physical-device tracking acceptance is pending.

### P2.7 Start/Stop main-isolate gate — PASS (2026-11-30)

Exact head 27ff0f757f0bf1a02b4008af0f8f1e47b7999d0c passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46362988362)
and [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46362988361).
The five new Dart transition tests passed in hosted CI. This is not an
end-to-end tracking Stop/FCM/native acceptance. Next, the existing disposable
emulator harness tests two separate faults: process termination while an
outer SQLite transaction holding a journal insert or discard is still open.
Neither transaction is marked successful. Both must recover in a new process.
Pending CI; no live apply or ACK.

### P2.8 SQLite rollback execution — PASS (2026-11-30)

Exact head 0124e5146c2f0bc178544dcc02ba784f67d75efb passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46365611059)
and [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46365611115).
Downloaded and independently verified all six base journal cases, the
post-commit recovery test, and both uncommitted insert/discard recovery
tests. All three host transcripts confirm the stage process stopped.
The debug APK artifact SHA-256 matched its CI checksum. Debug artifacts
are lab-only and not the immutable signed beta.6 candidate.

Next increment integrates the unwired reference coordinator and a live
read-only Android journal diagnostic in the Status screen. The native
inspection does not create a missing database, returns absent/empty/pending/
unknown, validates stored intent, and exposes no values or mutation methods.
New Kotlin and Dart tests are pending hosted CI. No remote configuration
apply, ACK or live Go control-plane integration is enabled.

### Android journal UI baseline — PASS (2026-11-30)

Exact 8b3cae8abc51e8a4cf0c2bd3cf3b1ea716e5d6bd passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46386785514)
and [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46386785511).
Downloaded artifacts, independently verified eight base journal tests plus
three distinct recovery transcripts (all three stage processes stopped),
and matched the debug APK checksum. This verifies native inspection behavior,
not an on-device UI walkthrough. Public HTTPS provisioning health/readiness
returned 200; no enrollment or production mutation was performed.

Next runtime increment reads persisted preferences using the same Android
backend without modifying the shared cache, reads the configured native SDK,
then rechecks preferences and the main-isolate operation generation. Missing,
unstable or malformed data is unknown, not an assumed match. No automatic
repair or ACK. New Dart/UI changes await hosted CI and device acceptance.

### Preferences/SDK diagnostic baseline — PASS (2026-11-30)

Exact 3971c8e5bceeb0192323e61effde83cfc21ab575 passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46409652339)
and [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46409652329),
including Flutter tests and eleven native journal/recovery cases. The next
increment adds an offline UI smoke on the same disposable emulator: launch
the installed debug APK, navigate to Status, and require actual visible
journal-absent and matching-nine-settings diagnostics on a fresh install.
No enrollment, Start, SOS or location request is exercised; no raw UI trees
are retained in artifacts. The new UI smoke is pending CI.

### Offline UI smoke baseline — PASS (2026-11-30)

Exact 395c85f2b6d5eff6beaf5c1f1f3b84053d8722ac passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46413032562).
The real APK launched offline and the visible Status diagnostics passed.
The initial run retained text evidence only. The next increment captures
PNG screenshots of the disposable synthetic home/tracking/Status views
in the existing evidence artifact, masking visible eight-digit synthetic
identifier nodes. Raw UI trees and unredacted screenshot bytes are not
uploaded. Screenshot capture remains pending its first hosted execution.

### Screenshot capture attempt (2026-11-30)

33037f4 passed Analyze, Flutter tests, APK build and all eleven native
journal/recovery cases. [Build run 46419870583](https://github.com/minhtuancn/traccar-client/actions/runs/46419870583)
failed only at UI smoke: home/tracking screenshots were captured but expected
Status diagnostics were not observed. The second screenshot shows a dimmed
Home view, consistent with an intervening modal (cause not yet proven).
The next harness explicitly denies notification permission on the disposable
API 35 emulator, reacquires navigation nodes after capture, retries only the
exact visible Status button and records allowlisted observation flags.
The same journal-absent and nine-field-match assertions remain mandatory.
No app runtime or production change. Screenshots are available in the failed
run's evidence artifact; Status capture remains pending.

### Offline UI screenshots and Status diagnostics — PASS (2026-11-30)

Exact 8b8ef57b5085d3f400b0e40ef700f0bc8dd8034e passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46423540214)
and [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46423540247).
Independently downloaded the evidence and verified eight base native tests,
three distinct process-death recovery tests, and UI smoke PASS.
The real API 35 emulator displayed the expected missing journal and all nine
configured values matching; the Status navigation succeeded on its first
recorded attempt. Screenshots are available in the
[CI evidence artifact](https://github.com/minhtuancn/traccar-client/actions/runs/46423540214/artifacts/15379989174)
under ui-screenshots. Home redaction may cover a whole merged Flutter
semantics node; the dark rectangles are masking, not application rendering.
The Status screenshot shows DEFAULT profile, INSTANT sync, zero queued
positions and no successful sync on a fresh offline install. These are
observations of a disposable device, not field GPS/delivery evidence.
Signed beta.6 is unchanged; no remote apply, live enrollment or release
promotion was performed.

### Beta pipeline preparation (2026-11-30)

The documentation checkpoint fa3b2bb passed
[Build](https://github.com/minhtuancn/traccar-client/actions/runs/46435803154)
and [Analyze](https://github.com/minhtuancn/traccar-client/actions/runs/46435803194).
The next development commit adds a mandatory native journal + real signed
APK offline emulator smoke before future beta draft creation. The candidate
is copied and checksummed before the debug instrumentation build, installed
only after removing the synthetic debug/test packages on the verified hosted
emulator, then checked again. Signed evidence has a separate directory and
records the exact APK hash. No signing secrets are used in the smoke step.
The signed-specific path is not executed by regular PR CI and remains
unverified until a new authorized beta build. It is not a same-key upgrade
test or proof of field GPS performance. No new beta was built or staged.

### Android signing lab and iOS build lane

The next increment enables a dedicated signing-lab branch trigger using
the existing Android signing workflow and certificate guard, without draft
creation or public readiness calls. A separately versioned lab APK is an
artifact only, not an authorized release. The signed APK offline UI gate
must pass before its artifact is uploaded. No physical acceptance is implied.

A separate read-only macOS workflow builds the unsigned iOS simulator app;
see IOS_READINESS. iOS source exists but enhanced native integration and
physical acceptance are incomplete. No Apple signing secrets were present
in the repository at this checkpoint; no App Store upload is authorized.

### Signed Android lab beta.7 — PASS (2026-11-30)

Exact signing-lab/beta.7 head 07378f162eaab22deb63000ea4786056f2f84574
passed [Beta Release CI](https://github.com/minhtuancn/traccar-client/actions/runs/46442341700).
The signed APK build, apksigner verification, known beta.3 certificate
SHA-256 1779fcc58da759bb71b1b65995039fa1cab6205361d53095005565e8dc52367f,
native journal/recovery and both debug/signed offline UI smoke passed.
Release creation/verification steps were skipped by the lab branch guard.
Version 10.2.0-beta.7+165 is an artifact only, not a published or draft
GitHub Release. Physical same-key upgrade, GPS/queue/Stop acceptance are
still pending. [APK artifact](https://github.com/minhtuancn/traccar-client/actions/runs/46442341700/artifacts/15390039790)
and [signed UI evidence](https://github.com/minhtuancn/traccar-client/actions/runs/46442341700/artifacts/15390218675).

PR b809822 Android Build and Flutter Analyze passed. The first iOS unsigned
build failed only at the Crashlytics symbol phase (missing flutterfire).
The next patch skips this upload on Simulator only, not on device builds.
See IOS_READINESS; the new iOS CI result remains pending.

### Device dashboard increment

Development PR 7c877e9 Android Build 46455767104 and Analyze 46455767099
passed; iOS run 46455767088 attempt 1 was cancelled, rerun queued.
A read-only dashboard accessible from the Home app bar now displays
observed tracking, configured server scheme (not reachability), Android
validated network, SDK queue/last sync, foreground/background location
permission, location services, battery level and power saver. Unknown or
malformed data is not treated as false/healthy. The new native method
does not request permissions or change tracking, settings or server data.
Added ACCESS_NETWORK_STATE normal permission for network observation.
Tests include decoder cases and a Flutter widget test; the hosted offline
UI smoke now requires dashboard navigation and retains 04-dashboard.png.
New CI has not yet executed. iOS native diagnostics are not implemented;
only shared tracking and URL fields are available there.

### Cross-platform dashboard baseline and activation QR

7ca6f880b161f27c06f87c7e3fedd84b6c02f5c3 passed Android Build
46461960026, Flutter Analyze 46461960580, and unsigned iOS Build
46461960095. Downloaded Android evidence confirms dashboard_observed=true
and ui_smoke=PASS; 04-dashboard.png retained. The iOS simulator zip
checksum passed. No iOS runtime smoke or screenshot yet.

The next increment adds a distinct activation-only scanner flow. The raw
43-character opaque provisioning code is validated using the same parser
in the manual dialog and service. QR scanning only fills the masked code
field; explicit registration confirmation is still required. No URL,
device ID or arbitrary settings can be supplied by this QR mode.
Existing configuration QR behavior is not modified except for safely
ignoring an empty barcode list. Android camera/registration field tests
and new CI remain pending; no network enrollment was performed.

### P0 credential and command hardening

QR baseline f80776e Flutter Analyze passed; Android run 46467803564 failed
during NDK download/extraction (SeekableByteChannel), not a proven QR defect.
The iOS QR build has not been accepted yet.

The security-first development increment adds verified Secure Storage
migration with conflict handling, five-attempt in-process throttling,
local re-authentication, explicit deep-link action confirmation, QR config
confirmation, and disables legacy FCM mutations and token registration.
Local Stop stays available. Shared fresh-install defaults retain existing
legacy fallbacks. Added five Dart migration/limiter tests; they await hosted
CI. This is not a fully enforced enterprise policy or a physical upgrade
result. See SECURITY_ROADMAP and TODO. Signed beta.7 remains untouched.

### P0 security verification and strict import

ee5d373 Android Build 46469780297 and Flutter Analyze 46469780123 passed;
iOS 46469780333 was cancelled, not a verified iOS regression.
The next patch rejects unsafe/duplicate/unrecognized import fields and
identity/server changes, previews old-to-new values, rechecks stopped
state and baseline at the write owner, and temporarily disables legacy
automatic managed writes. Four Dart import/review tests added; CI pending.
No physical device acceptance, signed artifact replacement or production
change. See SECURITY_ROADMAP for limitations and compatibility impact.

### Scoped local authorization checkpoint

3a551fc Android Build 46479182357 and Flutter Analyze 46479182468 passed.
iOS job 46479182505 was cancelled. Next patch adds three-minute scoped
local grants checked at configuration write dispatch, single-use import
and password authorization, lifecycle and credential-change revocation.
Six new Dart tests pending CI. No field or signed release acceptance.

### Material 3 appearance increment (2026-12-01)

Exact security head 6749aa6d101ab657e595a1b004469448820fccef passed
Android Build 46540914707, Flutter Analyze 46540914722 and unsigned
iOS Build 46540914700. This includes the scoped grant and strict
import regression tests; no physical security or upgrade acceptance.

The following development increment introduces ZalGpsTheme with shared
teal/navy Light and Dark Material 3 palettes, a persisted appearance
preference (system/light/dark) independent of tracking settings, a Home
tracking observation card, and bounded layout for larger screens.
Unknown SDK observations are explicitly labeled unknown; local tracking
state is not proof of delivery. No change to enrollment, policy grants,
remote command restrictions or signed beta.7. Two theme unit tests
and hosted build/UI checks await CI; actual new screenshots pending.

### Preset and palette checkpoint

096c585 CI was still running when the next incremental patch was prepared:
Android 46544135674, Analyze 46544135709, iOS 46544135817. Do not treat
this head as accepted before completion.

New patch adds six reviewed Android presets and three Dart catalog/buffer
tests. The same serialized import apply path enforces stopped state,
baseline and single-use authorization; a Batch/Offline import cannot
proceed when buffering is disabled. Android smoke now requires system
Light/Dark dashboard screenshots with a coarse pixel-luminance check.
The smoke keeps the existing offline/emulator-only and redaction guards.
Python syntax, localization JSON and git diff checks passed; new Dart
and emulator tests await CI. No new signed APK or production change.

### Accepted UI/preset baseline and help increment

096c585 all checks PASS (46544135674, 46544135709, 46544135817).
c416dc7 all checks PASS: Android 46544643502, Analyze 46544643433,
unsigned iOS 46544643378. Downloaded emulator evidence to
/mnt/shared500/ZalGPS/artifacts/client-presets-c416dc7-run46544643502.
Verified ui-smoke transcript shows both light/dark palette observations.
Evidence artifact 15438538107; debug APK artifact 15438727471.
This validates the system-following theme, not manual selection persistence
or actual field preset performance.

Optional guide/Help UI added with platform-specific EN/VI content and
independent read preference. Three Flutter widget tests await hosted CI.
No automatic GPS actions or new signed release. Physical acceptance and
iOS runtime screenshots remain pending.

### Policy guard increment

dadf58e Android Build 46549862490 and Flutter Analyze 46549862601 passed;
iOS 46549862734 cancelled. New code declares 16 Android OS-managed
configuration lock fields, reports ZalGPS owner flags and locks in a
read-only screen, and guards manual/import/preset/enrollment writes.
Four policy tests and one widget test added. JSON, XML, restriction key
and git diff checks passed; new Dart/native CI pending. Actual DPC policy
delivery and real Android Enterprise acceptance not verified.
No signed release or production mutation.

### Android policy compilation regression and correction

d9b3da11791f7e540afbe6d3f2851d74cdcedf90 passed unsigned iOS Build
46555867180. Android Build 46555867262 and Analyze workflow 46555867289
failed in compileDebugKotlin: KEY_RESTRICTIONS_PENDING belongs to
android.os.UserManager, not RestrictionsManager. This was a source
regression, not an NDK or runner failure.

The correction extracts ManagedFieldRestrictions.parse(Bundle) and uses
the public UserManager constant (API 22+). Pending or malformed policies
still fail closed. Four isolated native tests cover empty/unrelated keys,
valid locks, pending/invalid/unknown fields and actual standard-device
RestrictionsManager observation. CI requires exact start/pass records
for all four. The focused host transcript verifier passed 8/8 tests;
Kotlin build and native emulator tests await new CI. These are not actual
DPC-delivery tests: no device owner is provisioned or policy applied.
No changes to signed beta.7, production, or location permissions.

### Policy acceptance and iOS diagnostics

d36160c4ffcd52f7822e6d8b96d5250c55ad974d Android Build 46557210984
and Flutter Analyze 46557211091 passed; iOS 46557211255 queued at
observation. Downloaded evidence artifact 15443369364 to
/mnt/shared500/ZalGPS/artifacts/client-policy-d36160c-run46557210984.
Native managed-policy transcript shows OK (4 tests) and
INSTRUMENTATION_CODE: -1; offline UI smoke and both palettes PASS.
This is not actual DPC policy delivery on a managed device.

Next increment implements iOS read-only Core Location authorization,
location-services availability, battery and power-mode diagnostics with
shared Dart parsing. Unsupported fields stay unknown. Five-second
per-read timeouts limit UI waiting, not native execution. New CI pending.
No production or signed beta.7 changes.

### Simulator runtime preview lane

d6288ab Android 46559300732 and Analyze 46559300675 were in progress;
iOS 46559300595 queued when this increment was prepared. The new preview
lane builds a second unsigned debug target after archiving the original
app. It verifies the actual read-only native bridge and explicit
debug-simulator isolation marker, captures light/dark screenshots on a
new disposable iPhone simulator, and uploads distinct evidence.
Shell syntax and diff checks passed locally; macOS build/launch and
screenshots remain NOT VERIFIED until CI. No changes to signed beta.7,
release pipeline, or physical devices.

### Accepted iOS preview and immutable signed upgrade lab (2026-12-01)

d6288ab Android 46559300732, Analyze 46559300675, iOS 46559300595
all SUCCESS. a24e54a497cc3fec8d18c2f58eaed5f3ba7c0206 Android
46560102991, Analyze 46560103125, iOS 46560103012 all SUCCESS.
The isolated iOS preview evidence artifact 15445674231 (five files in
SHA256SUMS) and unsigned app artifact 15446042922 have been downloaded
and rechecked on shared500. The simulator preview marker reports
PASS, synthetic tracking/transport, no production SDK startup.
No real iPhone, background delivery or full production startup claim.

The original beta.6 draft APK (build 164, 70,902,202 bytes) and beta.7
signing-lab APK (build 165, 71,000,682 bytes) were downloaded/retained
and checked against the exact previously pinned SHA256 values.
Published beta.6 draft metadata and previous beta.7 signing evidence
agree on the certificate. Independent apksigner verification and
actual in-place upgrade are not yet verified.

New opt-in Build workflow dispatch input run_upgrade_lab starts a
separate hosted job with read-only contents/actions permissions and
no signing secrets. It fetches the exact draft and existing run
46442341700 artifact (not a rebuilt APK), verifies hash/size/signer/
package/version before installation, uses a new offline emulator,
edits only synthetic distance=57 via beta.6 UI, verifies it survives
reopen, then adb install -r beta.7 and compares first install time,
Device ID, URL, accuracy, distance and heartbeat. No uninstall or
clear-data between versions; no tracking start, SOS or enrollment.
Evidence excludes raw identifiers, preferences, XML and location.
Three local UI row-parser tests PASS; runtime and actual hosted
artifact access pending. No claim about real GPS, queue or password
migration, or field acceptance. No new signed release.

### Upgrade lab artifact access correction

d7d29468afe5981d8fb649df45468b03eb7733a0 Android 46631205156 and
Analyze 46631205110 PASS. iOS 46631205081 cancelled. Manual lab
46631217346 failed at draft download ("release not found"), before
any device installation. The ordinary Android job passed. The
read-only workflow token cannot access the draft via that route.
Use original successful Beta Release run 46209498063 at
269c08a70b63708bff1d0e04e456a16b8515777c, artifact 15289051844.
Downloaded its APK and verified pinned SHA256 and byte equality
with the previously downloaded draft. No new permission, token,
release, rebuild or publication. Explicit upgrade-only dispatch
skips the redundant standard Android job; PR checks remain unchanged.
Hosted artifact access, independent apksigner and runtime remain pending.

### Signed in-place upgrade accepted (offline emulator only)

5c217f05fdd2c6ad5da91122f8876df34986197d Android PR Build
46637698257 and Analyze 46637698318 PASS; iOS 46637698275 cancelled.
Opt-in same-key upgrade 46637688010 SUCCESS, evidence artifact
15483176509 downloaded to shared500/artifacts under
ZalGPS/artifacts/client-upgrade-beta6-beta7/run46637688010.
The transcript records independent SHA256/signer/version checks for
both APKs, a non-default configuration surviving reopen, in-place
upgrade with preserved first install time, and unchanged Device ID,
URL, accuracy, distance and heartbeat. No app uninstall/clear-data.
Queue, GPS delivery, password migration and physical Samsung acceptance
remain NOT VERIFIED/BLOCKED. No change to either signed binary.

### P0 credential record-loss guard

A separate non-secret expected-record marker is added to preferences.
The secure credential is verified and marker re-read before legacy
deletion; legacy plaintext and secure deletions both require readback.
If an expected secure key is missing, authentication fails closed rather
than treating it as a passwordless installation, including when stale
legacy data remains. Explicit authenticated password disable writes
an empty secure record rather than deleting the key. Existing
passwordless installations without records remain usable. Startup
migration shares the existing busy guard. Six new fake-store tests
cover missing records, incomplete marker writes, deletion failures,
disabled record loss and failed changes. Dart/physical tests pending.
This does not implement a salted KDF or persistent attempt throttling;
not a tamper-proof or cross-store atomic boundary. If both stores are
erased or rolled back, the marker cannot prove prior credential state.
Do not reset data to bypass a missing credential; use a separately
authorized recovery procedure. Stop remains available.

### Credential verifier increment

4a99f4c2ef325779bef54fe29911b415e5dd7a52 Android 46672789868
and Flutter Analyze 46672790553 SUCCESS; iOS 46672790338 not yet
accepted. New versioned PBKDF2-HMAC-SHA256 verifier and migration,
separate expected marker, fixed parameters and strict readback are
implemented. Ten Dart tests added; independent Python reference
digest computed, but Dart compilation and tests require hosted CI.
No signed release or production change. Phone latency and platform
Secure Storage behavior need field tests; durable attempt limiting
remains TODO. Offline upgrade PASS 46637688010 applies to immutable
beta.6 and beta.7, not this development increment.

### PBKDF2 CI acceptance and persistent retry checkpoint

fe4fd900c159d5d39911a3cfa8078920531c3d12 Android 46675875623,
Analyze 46675875466 and iOS 46675875228 SUCCESS. This accepts the
shared verifier and migration tests, not physical-device migration
or latency. Optional signed-upgrade job is intentionally skipped on PR.
Persistent retry budget, verified attempt reservation before KDF,
record-loss guard, clock checks and ten regression tests implemented.
No Dart SDK on LXC103; new compile/tests await hosted CI. Existing
signed beta.7 unchanged. No production changes.

### Scoped tracking/enrollment authorization checkpoint

51812743786f1fcc648b259bff30e0477d6dc646 Android 46768634842 and
Analyze 46768634966 SUCCESS; iOS 46768635022 cancelled. Start and
Enrollment scopes wired across production Dart entrypoints; Stop
invalidates prior intents/grants, remains credential-free, and is
explicitly available if tracking observation is unknown. Enrollment
rechecks grant, policy, identity and Stop epoch before dispatch and
finalization. Added three tests for scope/replay, revocation and
stale Start intent; static diff checks passed, actual Dart/Android/
iOS CI pending. No production enrollment or physical device changes.

### Scoped authorization accepted; recovery hold checkpoint

536232638080003e6b1cfb695bdb59510dffa7b3 Android 46808054655,
Analyze 46808054650 and iOS 46808054645 SUCCESS. This accepts
shared-code tests and simulator/emulator gates, not live enrollment
or physical tracking races. Android journal read now has a five-second
timeout. Absent/empty permits existing explicit operations; pending,
unknown, exceptions and timeout fail closed for manual settings,
reviewed import/preset, enrollment preflight/dispatch/finalization and
continuous Start. Start rechecks Stop epoch and grant after the
asynchronous journal observation. Localized recovery message directs
operator to Show status, never to delete app data. Import grant is
revoked on all exits. Stop remains independent and credential-free.
Four new guard tests added; JSON and diff checks passed, hosted CI
pending. This is a read-only observation; no staging or discard bridge,
no journal-driven write or rollback, no remote applied ACK. Existing
startup initialization, native watchdog, and manual single-position/
SOS are outside this guard. iOS lacks a native journal and is not
covered. Full ownership and startup recovery must precede wiring
a durable production transaction. No release or production changes.

### Recovery guard accepted; Settings privacy checkpoint

d6665e5228b8b3c8995bfa7b0d777069b9a79b6e Android 46815095437,
Analyze 46815095709 and iOS 46815095705 SUCCESS. Protected Settings
visibility, private dialog navigator, lock view (Material 3
light/dark), authorization change notifications and removal of
server URL from home are implemented. Four widget tests verify
no grant, expiry with an open editor, background/resume and
revocation. Dart compilation and actual widget tests await CI.
No native screenshot protection or full config transaction claim.
Signed beta.7 unchanged; no release or production changes.

### Settings privacy and protected logs checkpoint

e6da431 Analyze 46830385595 SUCCESS (all four privacy widget tests);
iOS 46830385515 SUCCESS; Android 46830385486 debug APK build and
instrumentation compilation SUCCESS but hosted runner lost communication
before emulator evidence upload. Android runtime NOT VERIFIED, not an
application failure diagnosis. A new scoped logs screen removes raw SDK
log retrieval, export and deletion from public operational status.
Logs scope required for fetch/share/confirmed clear; expired grant removes
the content subtree and late read results are ignored. Public status
now localizes known profile/sync values (P1 independent UX increment).
Added scope, locked screen and source regression tests; new CI pending.
No release, no new signed APK or production mutation.

### P1 diagnostic advice checkpoint

18f029a Android workflow 46868041507 completed Flutter analyze, tests,
debug APK and instrumentation compilation; emulator still running at
observation. Analyze workflow 46868041514 completed analyze and test
steps; full job and iOS 46868041479 not yet accepted. P1 adds bounded
read-only advice for explicitly observed location/permission, network,
HTTP transport, battery and power saving, with EN/VI translations.
Missing signals stay unknown; no issue found is not GPS delivery or
server availability evidence. Three pure tests and one extended dashboard
widget test await CI. No permission, tracking or configuration changes.

### Android acceptance and policy detail privacy checkpoint

338bad0cf4d41313f024b0fa83179f3e4d18e26e Android 46869573475
and Analyze 46869573502 SUCCESS. Artifact 15599025611 downloaded;
offline UI smoke PASS, journal absent, nine configured values matched,
light/dark palettes observed; eight native journal and four managed
policy tests PASS, three recover-after-process-death tests PASS.
Local checksum inventory verified after download, not signed provenance.
18f029a Android 46868041507 and Analyze 46868041514 SUCCESS.
iOS 46869573742 cancelled; attempt 2 requested on exact SHA, pending.
New P1 policy presentation exposes aggregate observations/count only
until independent policy grant; detail names localized EN/VI, no
configuration values, manual lock and grant expiry/background revoke
hide details. Native enforcement unchanged. New widget/scope tests
await CI; actual MDM and device acceptance still blocked.

### Policy refresh regression correction

0e05be0 Analyze 46874814803 and Android 46874814941 failed the
same policy refresh widget test (178 passed, one failed).
Root cause: expression-bodied setState callback returned the Future.
Keep the existing failing regression, start observation separately
and assign it within a synchronous block. Convert failed, synchronous
throwing or timed-out reads to unavailable; never expose stale
field details. Add failure and superseded-read regressions. New CI
pending. iOS 46869573742 retry did not execute simulator; latest
iOS runtime NOT VERIFIED. No release or tracking changes.

### Appearance persistence acceptance checkpoint

343614f68c5a7086f553e2f56030bfddbc5ae2b8 Android 46879119854 and
Analyze 46879119724 SUCCESS; 181 Flutter tests passed including
refresh failure and superseded-read regressions. iOS 46879119757
cancelled; latest iOS runtime remains NOT VERIFIED. Extend debug-only
offline emulator smoke: select explicit Dark against OS light, restart
and verify rendered palette; select explicit Light against OS dark,
restart and verify palette; return to System default and verify both
OS palettes. No clear-data, uninstall, location or enrollment actions.
Signed historical APK smoke unchanged. Python syntax/diff checks PASS;
new hosted emulator evidence pending. No device/production changes.

### f2acd94 acceptance and explicit Stop fault isolation

f2acd9459104a3c5a0f5f537e6579534033c3d68 Android 46886481928,
Analyze 46886481921, iOS 46886481859 SUCCESS. Android artifact
15608683343: offline UI smoke, manual_dark_restart, manual_light_restart,
system_follow_restored PASS. iOS artifact 15609770516: isolated
synthetic diagnostics preview PASS; production SDK not initialized.
Local evidence inventories SHA256 verified. Next P0 change dispatches
native Stop independently of preference I/O, attempts watchdog cancel
after native settles, reports native-unconfirmed or cleanup-incomplete
without exposing raw errors, and keeps gate ownership until all
operations settle. Four fault-injection unit tests added, CI pending.
Native operation hangs, native startup/watchdog races and physical
Stop/queue acceptance still open. No signing/release/deploy.

### Explicit Stop accepted on Android; watchdog guard checkpoint

930486b90ca26e7b200fa41a33add0c845c6cfe3 Android 46904586896
and Analyze 46904586928 SUCCESS; 185 Flutter tests passed including
all four injected Stop faults. iOS 46904587005 cancelled before steps,
rerun requested. Add app-layer watchdog read-only journal gate before
SDK reconstruction and again before recovery request and rescheduling.
Pending/unknown observations do not authorize watchdog recovery.
Existing journal instrumentation tests extended for absent/empty/pending/
corrupt decisions; source wiring ordering regression extended. CI pending.
No live journal writer, SDK boot/START_STICKY interception, stop of
existing active tracking, transaction ownership or release authorization.

### Startup recovery hold checkpoint

6e7e14f18dc8b325c14e6aa0f733c9d595193caf Android 46908597940 and
Analyze 46908574173 SUCCESS; iOS 46908574128 cancelled before steps.
930486b iOS retry also did not pass. Add two journal observations
before preference and SDK startup initialization; restricted screen
on recovery hold allows explicit Stop without constructing MainApp.
Five new pure/widget tests await CI. A hold can occur after preference
initialization and is not a native transaction. Stop may reconstruct
the existing SDK via its current native implementation; uninitialized
preferences can produce an ancillary cleanup warning. No claim of
verified stopped state, native boot exclusion, queue quiescence, or
production recovery. No signing/release.

### Beta.8 lab and upgrade harness checkpoint

762ab9e36254b08c3b0757bb8671105df857c39a Android 46927540415,
Analyze 46927540481 and iOS 46927540413 SUCCESS; 190 tests.
Separate signing-lab/beta.8 commit 01bf2aa6ce35c1bc6c7a4fbc4b2b680c2bfbe762
only changes candidate version/notes. Run 46994517131 attempt 1 passed
signed APK build, preparation, debug build and instrumentation compile,
then hosted runner lost communication; no uploaded APK or signed
emulator evidence. Exact-run retry requested; release HOLD.
Prepare reusable upgrade harness with immutable beta.7 baseline and
validated beta.8 metadata shape. CLI remains original beta.6->beta.7;
no beta.8 digest pinned, workflow activated or candidate upgrade
performed. Native recovery, GPS/queue/password and physical acceptance
remain open. No change to signed historical bytes.

### Signed beta.8 artifact accepted for isolated upgrade lab

Exact candidate 01bf2aa6ce35c1bc6c7a4fbc4b2b680c2bfbe762,
run 46994517131 attempt 2 SUCCESS; APK artifact 15697069693,
evidence 15697303614. Downloaded APK 72140782 bytes, SHA256
f75615c6f4d0a9a0b78757691889ba88d2a9bc100a5a8a8232bc5110680ce15d
matches artifact checksum and signed-emulator digest. Hosted signer
1779fcc58da759bb71b1b65995039fa1cab6205361d53095005565e8dc52367f.
Independent apksigner and aapt on downloaded bytes will run in the
offline upgrade job; no local Android SDK. Signed fresh UI smoke PASS.
Explicit opt-in pair beta7-beta8 pins both exact bytes; original pair
unchanged. No release, no deployment. Physical, queue, password and
native ownership remain open.

### Immutable beta.7 to beta.8 upgrade accepted

03dffcc6599c2f4c4c07c56382096760939087c5 dispatch 47103626189
SUCCESS, artifact 15715977978. Fresh offline emulator, independent
SHA256/signer/package/version both APKs, nondefault distance 57
persisted before upgrade, install -r and firstInstallTime unchanged,
ID/URL/accuracy/distance/heartbeat preserved. Evidence checksums
verified locally. Queue/GPS/password migration NOT VERIFIED in this run.

Add optional credential_check to the same immutable pair: set randomly
generated synthetic password through beta.7 UI, require wrong denial
and correct auth after restart, upgrade unchanged bytes, require wrong
denial and absence of protected field labels before auth, correct
original password and config, then restart and reauthenticate. No raw
UI tree, password or screenshots exported by harness. This will test
behavior only, not independently inspect encrypted storage records.
New hosted lab pending; no physical or production authorization.

### Credential lab retry checkpoint

Exact 1f46a7a4195a97323ca5da15615f5609c744bb85 run 47104864360
failed before baseline APK installation: both pinned APK hashes/signer/
version passed; subsequent offline guard failed. No password migration
or settings privacy result. Preserve fail-closed guard; OMP's scoped
change retries read-only isolation observations up to 30 seconds with
monotonic budget and checks deadline before accepting airplane mode
and disabled Wi-Fi. No change to APK bytes, no network enablement or
location permission. Not a hard real-time deadline. New hosted run
required. Prior 47104879839 Android failed resolving Kotlin plugin
2.3.21; Analyze passed, iOS cancelled. Do not change pinned SDK solely
for an unconfirmed repository-resolution problem.

Server web mock-first 3aef057ba both hosted jobs 47119624640 and
47119624463 SUCCESS (synthetic dashboard only, no live API).

### Private Client: explicit Stop persisted opt-out verification

A completed SharedPreferencesWithCache setBool call is not independent
evidence that command opt-out is persisted. Explicit Stop now reloads
the cache from the platform store and requires exactly false, otherwise
reports cleanupIncomplete. Native Stop and watchdog cleanup still
execute even on write or readback failure. Added two focused Dart tests
for stale/missing/wrong-type and failed readback, ordering and cleanup.
Source change only; Flutter test/Android CI not yet run on private.
No atomic multi-process guarantee, queue quiescence or production claim.
Original signed beta.7/8 remain unchanged.

### Private Client: protect partial identity at startup

Startup checks raw ID, URL and tracking/credential preference presence
before Android legacy normalization or fresh defaults. A partial, blank
or wrongly typed identity, or missing identity with existing configuration,
holds startup and exposes the restricted recovery/Stop UI, rather than
assigning a new device ID or overwriting the endpoint. Fresh installs
write ID last and reload/read back identity. Existing valid non-empty
identity retains existing legacy fallback behavior. Added three focused
Dart tests; full Flutter/Android acceptance pending. This is a preference
observation, not cross-store atomicity or a claim of native queue
quiescence. A completely erased preference store with remaining native
data cannot be distinguished by this classifier alone; interrupted fresh
initialization deliberately holds rather than automatically repairs.

CI 47171620563 at f19fe47: Flutter dependencies, Analyze and Test passed;
debug APK build canceled; job conclusion FAILURE. GitHub check annotation
reports hosted runner lost communication with server. No confirmed code
failure from that build; retry exact reviewed Private head with limits.

### Private Client: verify fresh defaults before committing identity

CI 47235156009 exact f5b28e9 SUCCESS: Flutter dependencies, Analyze,
Test and debug APK build. Analyze reported 49 nonfatal lint issues.
Fresh-install initialization now stages base and enhanced defaults
together, reloads the preference cache, checks exact types/values and
absence of an ID, writes the ID last and confirms all values again.
Existing-install defaults and fallback semantics are unchanged.
Any read/write failure or observed partial identity holds startup.
Six new Dart tests cover ordering, silent write failure, type mismatch,
existing data, observed concurrent ID and post-commit readback.
Flutter/Android acceptance of this new change is pending. This is not
atomic persistence, native-store recovery or cross-process exclusion;
a complete preference-store erase or failure after ID persistence
still needs separate recovery work. Signed beta.7/8 unchanged.

### Private Client: recheck verifier at credential migration boundaries

The exact v2 verifier is now re-read after marker persistence, before
each remaining legacy-copy deletion, after cleanup, and after an
authorized replacement. Any observed disappearance/change fails
closed without returning an authorization-capable verifier. Four
focused Dart tests inject storage loss at marker write, between
deletions, after final deletion, and first replacement. This reduces
the destructive migration window but cannot provide atomic secure
storage transactions or recover a lost final copy. No plaintext
fallback, retry bypass or signed APK alteration. Dart acceptance
pending; previous startup-default CI still tracked independently.

### Private Client: isolated SDK queue persistence acceptance

Prior f2dc00c CI 47321436587 SUCCESS (Flutter Analyze/Test and debug
APK). f884888 credential migration CI 47347843211 dispatched.
Add native instrumentation on the exact pinned SDK DatabaseQueue and
SQLDelight Android driver 2.3.2, using a UUID-named synthetic database
only. Two tests cover committed FIFO rows across driver close/reopen,
duplicate positions as independent rows, nullable position fields and
durable removal. The existing isolated Android harness now requires
both exact passing test names and successful instrumentation summary;
Python negative transcript tests reject incomplete/failed/wrong-class
evidence. No production tracker DB, GPS capture, network delivery,
signing changes, or SDK gitlink changes. Native compile/emulator run
still pending (full Build workflow disabled); this is not a process
death or signed upgrade proof. Real queue preservation across signed
APK upgrade remains NOT VERIFIED.

### Focused Private queue CI

Run 47355454672 exact fead176: SDK core, Python tools, provisioning,
Flutter Analyze/Test PASS; debug APK build canceled and native tests
skipped. GitHub annotation only "The operation was canceled"; root
cause unresolved. Added manual native_queue_only input to Flutter
Analyze workflow, scoped to exact private repository ID and reviewed
feature branch. It builds only the debug app and native test APK,
uses the disposable offline AVD and runs the two exact queue tests;
no signing, publication, live tracker DB, app UI or SDK change.
Normal Analyze behavior retained. Limits 30 minutes overall,
20 minutes compile, 10 minutes emulator. Exact focused CI pending.

### Focused queue CI correction

Run 47361960769 exact 753b256 FAIL before native compile: exit 127,
android/gradlew missing. The wrapper and wrapper JAR are ignored in
the repository; Flutter build initializes them. Restore the previously
successful Flutter debug build first, explicitly check generated
wrapper and APK, then compile Android instrumentation. Queue-only lab
installs Flutter's exact debug APK. Evidence directory initialized
before checkout with source SHA/repository ID and stage markers, so
early failures retain diagnostic context. Total timeout 45 minutes,
separate compile and emulator bounds. No weakening of queue assertions,
no signing/publication, no physical device or SDK change. Exact new
CI pending; no native queue PASS claim.

### G04: hosted emulator storage gate

47447969200 at 601d1bf: Python tools, Flutter debug APK and Android
instrumentation compilation PASS. Emulator setup failed while
extracting Android Emulator SDK: No space left on device. No actual
queue tests ran. Evidence artifact 15901946120 downloaded, exact source
and stage markers checked, checksummed at:
artifacts/client-native-queue-601d1bf-run47447969200/final.VcZ5UN
Focused workflow now checks disk headroom before build and emulator,
reclaims only allowlisted unrelated toolchains on the disposable
GitHub-hosted Linux runner if needed (20/12 GiB thresholds), and
reuses existing usable SDK components to avoid unnecessary updates.
No cleanup on self-hosted/Proxmox, no SDK gitlink changes, no test
assertion changes. G04 HOLD until actual exact native transcript.

### G04: separate compile and emulator runners

47453859235 exact b40b69c FAIL at before-build disk gate: root 72G,
available 12G initially, 18G after removing unused .NET; no remaining
allowlisted toolchains to reclaim. Threshold 20 GiB blocked before
compilation. Artifact 15903312512 retained and checksum verified at
artifacts/client-native-queue-b40b69c-run47453859235.4peGed.
Split focused lab into a compile-only hosted job and a fresh emulator
job. Debug/test APKs passed privately via same-run artifact (one-day
retention), exact SHA256, source SHA, run ID verified before install.
No release APK, signing secrets or source repo exposure. Separate
build/emulator evidence; minimums 12/15 GiB respectively, not measured
peak guarantees. No destructive changes to project or internal hosts.
G04 remains HOLD until exact emulator transcript PASS.

### G04 accepted; G05 committed queue process-death lab

Exact 2921e7b run 47480753828 SUCCESS across separate hosted runners.
Independent evidence verifier rehashed both APKs, matched repo ID,
run/source SHA, both runner checksums, disk gates and exact native
transcript: 2/2 PASS (committedRowsSurviveDriverReopen and
duplicatePositionsRemainIndependentFifoRows). Evidence artifact IDs
15916223978, 15916223326, 15915874595; archived checksummed on shared500:
artifacts/client-G04-accepted-2921e7b-run47480753828.RLYFCr.
G04 PASS for synthetic SDK SQLite queue only, not a signed upgrade.

G05 adds a separate synthetic database, commits three rows including
a duplicate, publishes fsynced readiness with stage PID while driver
remains open, confirms live PID, force-stops the disposable debug app,
confirms process exit and requires a different PID on recovery.
Recovery checks exact FIFO rows, drains and reopens empty. Host checks
offline isolated emulator before stage/stop/recovery. No real tracker
DB, no physical phone, no signing, no production network. The
interrupted stage is never counted as a passing test. Exact new
native CI still required; no claim for uncommitted queue transactions
or power loss or signed APK upgrade.

### G05 harness guard diagnostics

47484130696 exact 9195543: split compile PASS, emulator boot/install
PASS, G04 native 2/2 PASS again. G05 child script exited before stage
evidence (parent line 153); exact failed guard unknown. Evidence
15918491435/15918505981 archived checksummed at
artifacts/client-G05-9195543-run47484130696.XVbt5A.
Add named guard failures, bounded ADB calls and radio-state checks
with explicit phase markers. Reassert airplane mode and disable
Wi-Fi/mobile data only after verifying the sole disposable emulator.
Require offline state before stage, force-stop and recovery; no
relaxation of test assertions or device safety. Exact new CI pending.

### G05 accepted; G06 private immutable credential upgrade lab

Exact ac6ee1d run 47489357116 SUCCESS, both runner APK hashes and
G04 transcript verified independently. G05 stage PID 3222 stopped,
three offline checks PASS, interrupted stage not counted as a pass,
new-process committed FIFO recovery 1/1 PASS. All 3 native tests
passed; evidence and verifier archived with checksums:
artifacts/client-G05-accepted-ac6ee1d-run47489357116.jBdmnI
Artifact IDs 15920059078, 15919638942, 15920615316.
G05 PASS only for committed synthetic queue rows after Android
force-stop, not power loss, uncommitted transactions or signed upgrade.

G06 adds private manual signed_upgrade_only lab (exclusive of queue
mode), on disposable hosted runner only. Legacy public source is
read-only and exact immutable repo ID 1373792897, beta7 and beta8
run/attempt/commit/artifact IDs, APK SHA256 and sizes pinned. It uses
only the private workflow's read-only GitHub token; cross-repo artifact
access must succeed or stop. The existing signed upgrade harness
independently verifies the signer, package and version, then exercises
the baseline credential, wrong/valid credentials and in-place upgrade.
No new signing keys or publication. Actual GPS queue across APK
upgrade remains NOT VERIFIED; this old signed pair does not contain
the latest private code. Cross-repo token access and native lab
execution not yet verified. Release stays HOLD.

### G06: historical APK fetch PASS; offline preparation correction

47500346038 exact c621c54: private read-only cross-repo artifact fetch
PASS, both pinned APK bytes, original signer, package/version PASS.
Emulator boot PASS; Wi-Fi restored itself after the first offline
check and before baseline install; lab stopped without upgrading.
Evidence 15924168007 archived with checksums at
artifacts/client-G06-c621c54-run47500346038.vqZUZP.
Require the package to be absent before reasserting radio state,
observe three consecutive offline readings before installation,
and repeat that preparation after APK signature verification.
After installation boundary, observed isolation loss stops the
sole disposable emulator's app and fails; no reassert-and-continue.
Check offline before reading UI and immediately after both installs.
No change to credential assertions, APK pins or signing material.
Radio settings are observations, not proof of continuous network
isolation. Actual signed upgrade and password migration still pending.

### G06 historical upgrade accepted; G07 signing gate

Exact 00f57cb run 47539718968 SUCCESS. Independently verified artifact
15941570468 and ordered evidence of original signer, beta7 credential
before restart, wrong/valid authentication, in-place beta7→beta8
upgrade with unchanged firstInstallTime, ID/URL/accuracy/distance/
heartbeat preserved, wrong password denied and protected fields hidden,
original password accepted and preserved after restart. Archive:
artifacts/client-G06-historical-accepted-00f57cb-run47539718968.Fsj0W7
G06 historical configuration/credential UI PASS; GPS migration across
signed APKs, secure-store internals and latest private APK NOT VERIFIED.

G07 BLOCKED: metadata confirms all four original signing secret names
exist in legacy minhtuancn/traccar-client, none in private
vietkeynet/ZalGPS-client. GitHub does not expose secret values; no
attempt to extract them or generate a substitute key. Owner must use
original keystore and passwords from authorized backup, configure
four secrets directly in private repo Actions settings, never chat.
Existing development pubspec is beta.6+164; historical signed beta.8
is +166. Require future signing candidate >= beta.9+167 within 10.2.0
series. Do not bump the development version or create signing branch
until prerequisites are met. Disabled Beta Release workflow now
manual-only, read-only contents, no persistent checkout credential,
early secret presence guard and original certificate check before
signed Flutter build. Publication step remains disabled. Full signing
CI/emulator capacity and actual signed upgrade still NOT VERIFIED.
No release, no old repo writes or deletion.

### P0 legacy numeric migration hardening while G07 is blocked

G07 still has no private signing secrets; do not generate a substitute
key or start a signing branch. Harden Android startup migration:
replace int.tryParse(... ) ?? 0 with a fail-closed two-phase plan.
Validate every legacy decimal numeric field before any write; preserve
valid integers (including zero) and absent fields. Malformed strings,
overflow or unexpected types hold startup before SDK initialization.
Reload persisted snapshot (numeric fields plus identity) before each
write and confirm exact typed readback after it. Existing recovery
screen remains available. No range policy changes or arbitrary bounds.
Eight Dart tests added; hosted Flutter CI required. Not atomic against
concurrent native writes or power loss; a successful partial type
normalization may remain and is safe to retry. G06 historical proof
does not establish latest private release migration. No version bump.

### Current Private Flutter CI: separate test and build runners

47581974761 exact 7df1082: Flutter analyze and Flutter test steps
SUCCESS (including the suite with the 8 new migration tests); APK
debug build did not finish. GitHub annotation explicitly reports
"The hosted runner lost communication with the server." Build log
not available (log not found); root cause beyond loss of communication
is unknown, not a confirmed compiler or storage error. Archived
metadata/checksums:
artifacts/client-flutter-7df1082-run47581974761.IWp1Gx.
Split normal Flutter checks into test and debug-build jobs on fresh
hosted runners, retain original analyze check as an always-evaluated
aggregate requiring both success. Build depends on successful tests,
logs initial resources and APK SHA256, uploads evidence only (not
APK). Existing guarded private manual disk preflight reused; no
cleanup on internal hosts or ordinary PRs. Native queue and signed
upgrade modes unchanged. Latest split CI not yet verified; G07
still blocked by absent original signing secrets. No signing/version
changes or publication.

### Flutter CI accepted; upgrade-default readback guard

Exact c922048 run 47588584758 SUCCESS on both test and debug build
runners plus analyze aggregate. All eight legacy integer migration
tests appeared as passed in the CI log. Evidence artifact 15961338821,
archived with checksums at:
artifacts/client-flutter-c922048-run47588584758.SWyk7D
The runner-reported debug APK digest is retained; APK bytes not archived
or independently rehashed. Analyzer reports 48 nonfatal issues.

While G07 remains blocked (no private signing secrets), close the
remaining startup default write gap: existing upgraded installations
fill only missing enhanced preferences, validate types before writes,
reload and compare observed identity/tracking snapshot before and after
each write. Existing nondefault values remain intact. Bind migration
and upgrade-default reads to the initial existing ID/URL. Recovery hold
on mismatched state, write/read failure, or malformed types. Seven
new Dart tests, exact hosted CI still needed. No atomic transaction,
no cross-process locking, no protection against an unobserved race
between check and write, and no new numeric range policy. No change to
APK version/signing or release workflow state.

### Upgrade defaults tests PASS; Maven Central 429 and UI lifecycle

47594899774 at 709c762: all seven upgrade-default tests PASS in
Flutter CI log; analyze/test job SUCCESS. Debug build failed resolving
Kotlin dependencies (Maven Central HTTP 429, two Flutter attempts);
resources before build 18 GiB disk, 6.8 GiB available RAM. Aggregate
correctly failed. Evidence artifact 15964487009, archived checksums:
artifacts/client-flutter-709c762-run47594899774.Cy3RFs.
Normal debug build now retries only explicit Maven Central HTTP 429
dependency resolution, up to three outer attempts with 30/60s backoff.
Compiler errors and ambiguous failures stop; all attempt logs retained.
No mirror or dependency version changes, no retry of signing jobs.
Five fake-command tests exercise recovery, exhaustion, compilation
failure, mixed failure and HTTP 403. Hosted retry path still unverified.
Address five use_build_context_synchronously infos in password service
and settings: guard context mounted and authorization generation
before post-await notices; QR navigation checks its own context.
No change to authentication acceptance, retry accounting or scopes.
Previous analyzer had 48 infos; exact new CI required. G07 remains
blocked; no signing or release changes.

### Flutter CI accepted; low-risk analyzer cleanup

Exact 4d160c7 run 47611136964 SUCCESS (Flutter analyze, tests, debug
APK build and aggregate). Analyzer 48 -> 43 infos, no remaining
use_build_context_synchronously warnings. Build succeeded on first
outer attempt, so real Maven 429 retry recovery still not observed.
Artifact 15971454153 and CI logs archived with checksums:
artifacts/client-flutter-4d160c7-run47611136964.LP6V5Y.
APK digest reported by runner, APK bytes not archived.

Address 17 remaining syntax infos (14 control-flow braces, 2 unused
parameter names, 1 interpolation) without changing authorization,
validation, tracking policy or release conditions. Do not suppress
the remaining 26 Material/GlobalMaterialLocalizations deprecations
reported by hosted Flutter. Defer library migration until SDK,
dependency and Android/iOS UI compatibility are verified. Exact
new CI required. G07 remains blocked on original signing secrets;
no version/signing/publication changes.

### C01 accepted; C02 bounded read-only configuration observation

Exact 4f968d7 run 47679413108 SUCCESS; independent G04/G05 verification
of same-run APKs, FIFO and force-stop recovery passed. Evidence:
artifacts/client-native-current-4f968d7-run47679413108.J8X0du.
Not proof of live GPS or signed upgrade.

C02 candidate bounds native configured-settings readback and each local
observation step to five seconds, returning unknown on failure and
checking the writer/Stop epoch after each step. A timeout cannot cancel
an underlying platform call; this is read-only diagnostic hardening,
not durable native ownership, atomic mutation or an applied ACK.
Six regression tests added; hosted Dart CI required. No SDK writes,
journal clear, live remote apply, signing, or version changes.

### Self-hosted only: lightweight reference lane candidate

GitHub-hosted CI remains disabled by owner policy. The existing registered
private-runner-preflight path has a development-branch-only manual reference
test variant, guarded by exact repo/ref/SHA, runner-216 identity, local ext4
logical rootfs and free disk, pinned checkout with no persisted credentials,
and the additional zalgps-reference-ready label. The default branch
read-only preflight is unchanged. Do not assign the new label or dispatch
until physical backing, allocation, idle status and trust boundary are
independently verified; the logical block-device check alone is insufficient.
Run only synthetic Python reference/verifier tests, no installs, service,
container, signing, emulator or Flutter build. Each invocation cleans its
own checkout and synthetic temp directory on normal completion; abrupt host
failure can leave files and requires scoped review. This does not establish
C02 Dart acceptance or full Android/Server build readiness. No hosted fallback.
