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
