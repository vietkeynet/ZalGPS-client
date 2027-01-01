import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Optional notification transport only. No authorization, tracking, account
/// or configuration operation may depend on Firebase availability.
class PushService {
  static Future<void> init() async {
    // iOS needs its own ZalGPS registration; never initialize the old
    // upstream Firebase project. Other platforms are not configured.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await Firebase.initializeApp();
    // Preserve the permission flow; auto-init and token registration remain
    // off until an authenticated first-party registration endpoint is ready.
    await FirebaseMessaging.instance.requestPermission();
  }

  static Future<void> refreshRegistration() async {
    // No token sent to a user-configurable GPS ingestion URL.
  }
}
