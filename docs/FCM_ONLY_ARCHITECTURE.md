# ZalGPS first-party data boundary (owner decision 2026-12-08)

Firebase is optional FCM transport only. Keep firebase_core and
firebase_messaging; no Firebase Auth, Firestore, Realtime Database, Storage,
Analytics, Crashlytics, remote config or device management. No crash reports
or location/account data to Firebase. GPS ingestion, accounts, credentials,
tenant authorization, policies, device enrollment and audit remain on the
first-party ZalGPS server and its own database.

Startup/configuration/SDK recovery must complete without Firebase. Push
initialization is asynchronous and best effort after core startup; Android
auto-init is disabled until first-party authenticated token enrollment is
implemented. Legacy iOS Firebase registration is not bundled or initialized;
iOS FCM requires a separate ZalGPS registration and APNs acceptance.

Future FCM HTTP v1 messages contain only a fixed wake-up hint, no coordinates,
account/device identifiers, command arguments, tokens other than FCM routing
token, credentials or business data. Firebase sees transport metadata and the
FCM registration token. The client fetches authorized pending work over the
first-party HTTPS control plane; validate tenant/device scope, replay and
expiration server-side. No command execution directly from FCM. Poll/retry
fallback must work if FCM is unavailable. Registration, rotation, revocation,
delivery retry and audit on first-party infrastructure. Server-only FCM
credential via private secret mount; no service account in app or repository.

Source gate is not runtime acceptance. Verify resolved Gradle/Flutter/iOS
dependencies, merged manifests and network destinations; simulate missing
Google services/network and verify startup, tracking, account and device
management still work. Then validate optional FCM on a real Android device.
Do not enable historical release workflows or push unreviewed Firebase keys.
