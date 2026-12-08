# Independent ZalGPS Android line — release gate

Owner approved 2026-12-08: net.go7s.zalgps, 1.0.0-beta.1+1, new
PKCS12 RSA4096 release key with alias zalgps-release and 30-year validity.
Legacy org.traccar.client installations and signed artifacts remain separate.
Do not change SDK Kotlin/Java namespace or method-channel protocol merely
because installed app ID changes. Fresh installation and upgrade within
the new line are both mandatory acceptance tests.

Run the read-only first-release source gate after the public signer digest
has been approved: python3 tool/verify_new_product_identity.py --certificate
PUBLIC_SHA256 (one line). It intentionally returns BLOCKED on the current
legacy source. This is a conservative initial cutover check, not APK
verification, not proof of Firebase registration/service functionality,
not a replacement for runtime or isolated signing acceptance. Before
subsequent versions, evolve the first-release-specific version rule.
The guard currently requires explicit literal pins in the Dart/native and
Python release tools; adapt it if a reviewed single-source pin is introduced.

Work order: obtain actual new Firebase Android app registration/configuration
and verify FlutterFire options; review stale package-bound Transistorsoft
license (no direct background_geolocation dependency in current pubspec;
confirm dependency graph before removal, otherwise obtain proper entitlement);
establish secure signer custody and independently recoverable encrypted backup;
then migrate package/version, deep links, provisioning, MDM, manifest, updater,
metadata/verifier tools, test harness package selectors, and release workflow
together. Keep SDK class names where appropriate. Do not fake Firebase JSON
or use the legacy signer. The disabled historical hosted workflows must
remain disabled until reviewed self-hosted replacement. No key values in git,
CI logs or shared runners. iOS bundle/FCM/MDM verification is separate.

## Migration candidate (2026-12-08)

Public signer fingerprint approved from the generated and verified PKCS12:
0f327ff3caab557d0e15f32ef8b33e327ec25fa6c4f953c8d5b6c838fbe6fd18
The candidate changes installed Android identity, version, custom URI consumers,
native/Dart updater signer pins, Python manifest/catalog validators and
current test package selectors. Kotlin classes and SDK protocol remain.
Firebase google-services.json and FlutterFire options still point to old
registration and must be replaced with genuine newly registered config.
The stale package-bound license remains until dependency/entitlement review.
Historical signed-upgrade tools and disabled workflows remain historical,
not a new-line release path. Prepare a separate reviewed self-hosted signing
and same-new-line upgrade workflow; do not dispatch the legacy workflow.
No runtime or APK acceptance. Keep candidate local until remaining gates
and actual Flutter/Android tests pass.

## Android legacy license review (2026-12-08)
The pinned Flutter traccar_client_sdk 1.0.11 archive was checked against its
pub.dev SHA256; source, native Android variant AAR/classes and Maven dependency
metadata contain no Transistorsoft references. The app has no direct legacy
background-geolocation dependency. Removed only the obsolete Android manifest
license metadata; no replacement license or change to location permissions,
SDK, iOS or signer. Full resolved Gradle/Flutter dependency graph, merged
manifest and on-device background tracking remain mandatory runtime gates.
Firebase genuine new Android registration is still required.
