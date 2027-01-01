import 'dart:io';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_android/shared_preferences_android.dart';
import 'package:traccar_client_sdk/traccar_client_sdk.dart';

import 'tracking_defaults.dart';
import 'startup_identity_guard.dart';
import 'legacy_integer_migration.dart';

class Preferences {
  static Future<void>? _initFuture;
  static late SharedPreferencesWithCache instance;

  static const String appearance = 'zalgps_appearance';
  static const String guideRead = 'zalgps_guide_read_v1';
  static const String id = 'id';
  static const String url = 'url';
  static const String accuracy = 'accuracy';
  static const String distance = 'distance';
  static const String interval = 'interval';
  static const String angle = 'angle';
  static const String heartbeat = 'heartbeat';
  static const String buffer = 'buffer';
  static const String wakelock = 'wakelock';
  static const String stopDetection = 'stop_detection';
  static const String preferPlatformProviders = 'prefer_platform_providers';
  static const String password = 'password';
  static const String credentialRecordExpected = 'zalgps_credential_record_expected_v1';
  static const String credentialVerifierExpected = 'zalgps_credential_verifier_expected_v2';
  static const String passwordRetryExpected = 'zalgps_password_retry_expected_v1';
  static const String provisioningEligible = 'provisioning_eligible';
  static const String provisionedName = 'provisioned_name';
  static const String locationCommandsAllowed = 'location_commands_allowed';

  // Fork-only reliability settings. These are intentionally stored outside
  // the published traccar_client_sdk 1.0.11 Dart Config and applied through
  // the Android native bridge after every base init/setConfig call.
  static const String adaptiveTracking = 'adaptive_tracking';
  static const String syncMode = 'sync_mode';
  static const String syncBatchSize = 'sync_batch_size';
  static const String syncBatchInterval = 'sync_batch_interval';
  static const String heartbeatMaxAge = 'heartbeat_max_age';

  static Future<void> init() async {
    _initFuture ??= _createInstance();
    await _initFuture;
  }

  static Future<void> _createInstance() async {
    instance = await SharedPreferencesWithCache.create(
      sharedPreferencesOptions: Platform.isAndroid
          ? SharedPreferencesAsyncAndroidOptions(
              backend: SharedPreferencesAndroidBackendLibrary.SharedPreferences,
            )
          : SharedPreferencesOptions(),
      cacheOptions: SharedPreferencesWithCacheOptions(
        allowList: {
          appearance,
          guideRead,
          id,
          url,
          accuracy,
          distance,
          interval,
          angle,
          heartbeat,
          buffer,
          wakelock,
          stopDetection,
          preferPlatformProviders,
          password,
          credentialRecordExpected,
          credentialVerifierExpected,
          passwordRetryExpected,
          provisioningEligible,
          provisionedName,
          locationCommandsAllowed,
          adaptiveTracking,
          syncMode,
          syncBatchSize,
          syncBatchInterval,
          heartbeatMaxAge,
        },
      ),
    );
    // Inspect before any normalization or default write. Appearance/help
    // preferences alone do not identify an existing tracking configuration.
    final originalId = instance.get(id);
    final originalUrl = instance.get(url);
    final identity = classifyStartupIdentity(
      id: originalId,
      url: originalUrl,
      hasPriorConfiguration: {
        accuracy, distance, interval, angle, heartbeat, buffer, wakelock,
        stopDetection, preferPlatformProviders, password,
        credentialRecordExpected, credentialVerifierExpected,
        passwordRetryExpected, provisioningEligible, provisionedName,
        locationCommandsAllowed, adaptiveTracking, syncMode, syncBatchSize,
        syncBatchInterval, heartbeatMaxAge,
      }.any((key) => instance.get(key) != null),
    );
    if (Platform.isAndroid && identity == StartupIdentity.existing) {
      const numericKeys = {
        interval, distance, angle, heartbeat,
        syncBatchSize, syncBatchInterval, heartbeatMaxAge,
      };
      await normalizeLegacyIntegers(
        keys: numericKeys,
        readPersisted: () async {
          await instance.reloadCache();
          final snapshot = {
            for (final key in {...numericKeys, id, url}) key: instance.get(key),
          };
          if (snapshot[id] != originalId || snapshot[url] != originalUrl) {
            throw const StartupIdentityHold();
          }
          return snapshot;
        },
        write: (key, value) => instance.setInt(key, value),
      );
    }
    if (identity == StartupIdentity.fresh) {
      final newId = (Random.secure().nextInt(90000000) + 10000000).toString();
      const defaults = <String, Object>{
        url: TrackingDefaults.serverUrl,
        accuracy: TrackingDefaults.accuracy,
        interval: TrackingDefaults.interval,
        distance: TrackingDefaults.distance,
        heartbeat: TrackingDefaults.heartbeat,
        wakelock: TrackingDefaults.wakeLock,
        buffer: TrackingDefaults.buffer,
        stopDetection: TrackingDefaults.stopDetection,
        provisioningEligible: true,
        locationCommandsAllowed: false,
        adaptiveTracking: TrackingDefaults.adaptiveTracking,
        syncMode: TrackingDefaults.syncMode,
        syncBatchSize: TrackingDefaults.syncBatchSize,
        syncBatchInterval: TrackingDefaults.syncBatchInterval,
        heartbeatMaxAge: TrackingDefaults.heartbeatMaxAge,
      };
      await initializeFreshIdentity(
        defaults: defaults,
        idKey: id,
        newId: newId,
        write: (key, value) async {
          switch (value) {
            case String value:
              await instance.setString(key, value);
            case int value:
              await instance.setInt(key, value);
            case bool value:
              await instance.setBool(key, value);
            default:
              throw const StartupIdentityHold();
          }
        },
        readPersisted: () async {
          await instance.reloadCache();
          return {
            for (final key in {...defaults.keys, id}) key: instance.get(key),
          };
        },
      );
      return;
    }

    // Fill only missing enhanced settings on upgrades. Hold startup if
    // persisted identity or any observed tracking setting changes.
    const upgradeDefaults = <String, Object>{
      adaptiveTracking: TrackingDefaults.adaptiveTracking,
      syncMode: TrackingDefaults.syncMode,
      syncBatchSize: TrackingDefaults.syncBatchSize,
      syncBatchInterval: TrackingDefaults.syncBatchInterval,
      heartbeatMaxAge: TrackingDefaults.heartbeatMaxAge,
    };
    await initializeMissingUpgradeDefaults(
      defaults: upgradeDefaults,
      write: (key, value) async {
        switch (value) {
          case bool value:
            await instance.setBool(key, value);
          case String value:
            await instance.setString(key, value);
          case int value:
            await instance.setInt(key, value);
          default:
            throw const StartupIdentityHold();
        }
      },
      readPersisted: () async {
        await instance.reloadCache();
        final snapshot = {
          for (final key in {
            ...upgradeDefaults.keys, id, url, accuracy, distance, interval,
            angle, heartbeat, buffer, wakelock, stopDetection,
            preferPlatformProviders, provisioningEligible,
            locationCommandsAllowed,
          }) key: instance.get(key),
        };
        if (snapshot[id] != originalId || snapshot[url] != originalUrl) {
          throw const StartupIdentityHold();
        }
        return snapshot;
      },
    );
  }

  static bool get canEnroll => instance.getBool(provisioningEligible) == true;

  static bool identityChanged({
    required String? currentId,
    required String? currentUrl,
    String? nextId,
    String? nextUrl,
  }) => (nextId != null && nextId != currentId) ||
      (nextUrl != null && nextUrl != currentUrl);

  static Future<void> disableEnrollment() async {
    if (canEnroll) await instance.setBool(provisioningEligible, false);
  }

  static Config buildConfig() {
    return Config(
      serverUrl: instance.getString(url) ?? '',
      deviceId: instance.getString(id) ?? '',
      location: LocationConfig(
        accuracy: switch (instance.getString(accuracy)) {
          'highest' => Accuracy.highest,
          'high' => Accuracy.high,
          'low' => Accuracy.low,
          _ => Accuracy.medium,
        },
        distanceMeters: instance.getInt(distance) ?? TrackingDefaults.legacyMissingDistance,
        intervalSeconds: instance.getInt(interval) ?? TrackingDefaults.legacyMissingInterval,
        angleDegrees: instance.getInt(angle) ?? TrackingDefaults.angle,
        heartbeatIntervalSeconds: instance.getInt(heartbeat) ?? TrackingDefaults.legacyMissingHeartbeat,
        stopDetection: instance.getBool(stopDetection) ?? TrackingDefaults.stopDetection,
      ),
      wakeLock: instance.getBool(wakelock) ?? TrackingDefaults.wakeLock,
      buffer: instance.getBool(buffer) ?? TrackingDefaults.buffer,
      preferPlatformProviders:
          instance.getBool(preferPlatformProviders) ?? TrackingDefaults.preferPlatformProviders,
    );
  }
}
