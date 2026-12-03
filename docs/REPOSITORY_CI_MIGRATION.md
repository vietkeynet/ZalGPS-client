# ZalGPS repository identity and CI transition — 2026-12-03

## Verified repository inventory

| Product | Existing canonical repository | Target display/repository name |
| --- | --- | --- |
| Client | minhtuancn/traccar-client | ZalGPS-client |
| Server | vietkeynet/ZalGPS-server | ZalGPS-server (unchanged) |
| SDK | minhtuancn/traccar-client-sdk | ZalGPS-client-sdk |

All three are public GitHub forks of Traccar, with ADMIN access and
Actions enabled. Descriptions, homepage documentation links and topics
updated to ZalGPS. Repository names, owners, default branches and
visibility unchanged pending compatibility review. Keep original
license, notices and upstream attribution.

## Rename / private transition gates

GitHub public forks cannot independently become private. Prefer
non-destructive fork-network detachment (if eligible) or a separately
authorized standalone private repository. Do not delete the originals,
recreate names, transfer ownership or mirror secrets. Preserve branch,
tag, issue/PR, release and CI evidence; a git mirror alone does not copy
Actions secrets, issue/PR metadata, artifacts or release assets.
Private migration cannot retract public clones or historical disclosures.

Rename impacts are more than Git URL redirects:
- Client workflow build.yml hardcodes repository identity for the signed
  upgrade lab, GH_REPO and artifact API lookup.
- Dart update_manifest.dart, Android UpdateInstaller.kt, generator and
  associated tests pin the legacy GitHub release URL. Existing signed
  APK bytes cannot be edited. Verify actual update behavior through
  redirects; do not assume it. Preserve published releases and update
  catalog; never expose access tokens in clients.
- SDK .gitmodules URL and gitlink checkout, integration tests, iOS
  dependency strategy and upstream attribution must stay reproducible.
  A private SDK requires separately scoped checkout credentials; repo
  GITHUB_TOKEN does not automatically grant another private repo access.
- Server Go module import path, artifact publishing workflow repo guard,
  external consumers and Coolify deployment references require review
  if changed. Existing Server name already matches product.
- Update all active automation prompts, runner workspaces, OMP handoff,
  origin URLs, webhooks/deploy keys, artifact pins and runbooks after
  approved transition. Preserve historical evidence identifiers and
  do not reuse legacy namespace while signed APKs depend on it.

Before rename: finish active exact-SHA CI, inventory dependencies and
back up refs/evidence; introduce and test a stable signed HTTPS release
catalog or compatible legacy URL path before any cutover. Verify old
signed beta updates on an authorized emulator/test device. After rename,
check PR/CI visibility and permission, recursive submodule checkout,
artifact retrieval, signing identity, both upgrade pairs and rollback.
Do not rebuild or overwrite beta.7/8.

## CI operating model

Public: existing standard hosted Linux/macOS workflows; private:
included compute/storage allowance depends on owner plan, excess usage
may be billed; budget and permissions must be checked first.
Prefer dedicated self-hosted Linux for Go/Flutter analyze/tests and
web checks, only if runner resource, storage and trust isolation pass.
Android emulator requires KVM and validated capacity; signing remains
isolated with repository secrets and original certificate. iOS build
requires macOS/Xcode; retain hosted macOS selectively unless an
authorized compatible Mac runner exists. Do not dispatch production
release workflow. Never run untrusted public PR code on privileged
self-hosted infrastructure. Keep shared500 for source/evidence; no NVMe512.
Use path filters/concurrency only after preserving required gate coverage.

References: GitHub Docs — [fork visibility](https://docs.github.com/en/pull-requests/reference/forks),
[detaching forks](https://docs.github.com/en/pull-requests/how-tos/work-with-forks/detaching-a-fork),
[renaming](https://docs.github.com/en/repositories/creating-and-managing-repositories/renaming-a-repository),
[Actions billing](https://docs.github.com/en/actions/concepts/billing-and-usage).

## Transition preparation checkpoint

Client canonical GitHub repository ID 1373792897; server 1473958984;
SDK 1373820526. All currently have no repository-level self-hosted runner.
Client upgrade CI now gates the same numeric repository identity rather
than the mutable owner/name and resolves the current GH_REPO from GitHub
context. Historical run/artifact IDs and checksum/signature checks are
unchanged. A new standalone repo would require a separately reviewed ID
and explicit cross-repo artifact access; do not weaken the guard.
Hosted CI acceptance pending. Existing APK release endpoint unchanged.

GitHub self-service Leave fork network is permanent and may lose PRs,
issues, watchers and other metadata even if eligible. Prefer a
support-assisted preservation assessment before detaching; do not use
self-service or delete/recreate for repositories with required history.
Private local inventory stores ref/PR/release indexes, settings and secret
names only; it is NOT a full metadata or git/asset backup. Keep original
repositories and verified APKs intact. No runner registration or billing
change until isolated runner and actual quota are confirmed.

## Private source candidate — cutover preparation

Private Client is vietkeynet/ZalGPS-client, repository ID 1482336739.
Private Server is vietkeynet/ZalGPS-server-private, ID 1482337379.
Public SDK transferred with ID 1373820526 unchanged, now
vietkeynet/ZalGPS-client-sdk; old clone redirect and exact refs verified.
Public release-only catalog vietkeynet/ZalGPS-releases, ID 1482336035,
contains README only, Actions disabled; no approved release exists yet.
The future client updater, Kotlin installer and manifest generator pin
the new release catalog, not private source. Existing signed beta.7/8
bytes are immutable and still pin the old URL; transition requires a
separately tested same-signer bridge/manual upgrade. Never reuse old
namespace or assume redirects satisfy the old URL policy.
Private signing workflow scoped to signing-lab branches only; no draft
publication in source repo. Existing cross-repository signed upgrade
lab remains blocked on explicit approved artifact retrieval, not
relaxed repo guard. No old signing secrets copied. Actions remain
disabled at destination until runner/budget and secrets management
are approved. No production deployment, public upload or agent cutover.

## Private runner acceptance — 2026-12-03

Private Client Actions enabled for manually dispatched read-only
preflight. Default branch commit 66009bd7550332799a0d9f905ed68ede9850d36a,
[run 47143554545](https://github.com/vietkeynet/ZalGPS-client/actions/runs/47143554545)
SUCCESS. Inherited Analyze, Build, Beta Release, Release and Update
Translations workflows disabled manually before enablement.
No checkout, signing secrets, build or publication in the preflight.
Runner-216 matched its specific standby label and reported non-root
UID 1000, 2 CPUs, 5 GiB RAM, about 19.7 GiB root filesystem free,
Git and Docker daemon access. Java/Flutter/Dart/Go/adb/apksigner
not available on PATH, KVM unavailable. This proves private runner
routing and read-only inventory, not Android, iOS, Go or container
build acceptance. Physical rootfs backing remains NOT VERIFIED
(node99 name not resolvable from coordinator); no heavy build.
Evidence on shared500 has checksum verification. Server Actions
still disabled. Keep new workflows manual and repository-ID bound;
do not enable legacy publish flows or unreviewed PR workflows.
Existing private development branch 86f056a preserves the pinned SDK
and public release catalog; release APK signing requires securely
re-provisioned same certificate/key from authorized custody.
GitHub Actions secret values cannot be retrieved through the API.
No release upload; beta.7/8 unchanged.


## Private Client credential lab follow-up — 2026-12-04

Historical public run 47136063422 at 27db90e reached
`ui_stage_credential_submit=PASS`, then `ui_stage_wrong_credential_prompt=FAIL`
before any in-place upgrade marker. Exact beta.7 build source
07378f162eaab22deb63000ea4786056f2f84574 verified read-only: `_changePassword`
awaits `setPassword` after dialog result; `authenticate` skips the prompt if
the stored password is null/empty. Immediate force-stop after Save is a
plausible persistence race, not a proven root cause. Candidate lab requires
editor closure and correct credential UI authentication with unchanged
configuration before process recreation. Original post-recreation wrong/valid
credential and protected-field checks remain. No preference injection, secret
logging, APK modification or signing. Private Build workflow remains disabled;
exact emulator acceptance BLOCKED by runner and approved artifact access.

## Public artifact-only release verification

Before publishing, obtain exact APK SHA256, version/build and certificate
verification from an accepted private signing run, not from the public
release metadata itself. New read-only tool verify_public_release.py
checks the three expected downloaded assets (APK, checksum, update JSON),
GitHub asset digests/sizes and fixed public URLs, strict manifest values,
and the independent expected APK digest. It handles draft and published
metadata; no extra attached assets, symlinks or manifest fields accepted.
Run apksigner and verify application ID/version independently; metadata
is not a cryptographic signature check. Public release notes must be
sanitized, no internal run/commit references or CI logs. GitHub-generated
source archives refer only to the release catalog README, not private
source. No publish, tagging or signing credentials added by this tool.
Private signing/cross-repo artifact retrieval and signed upgrade still HOLD.
