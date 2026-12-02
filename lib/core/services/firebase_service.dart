import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:peace_channel/firebase_options.dart';

/// Initializes Firebase and configures Firestore offline persistence.
///
/// Initialization is guarded so local builds or widget tests without native
/// Firebase config files (`google-services.json` / `GoogleService-Info.plist`)
/// fail gracefully instead of crashing on startup.
abstract final class FirebaseService {
  static bool _initialized = false;

  /// Whether [Firebase.initializeApp] succeeded in the current session.
  static bool get isInitialized => _initialized;

  /// Initializes Firebase and enables Firestore offline persistence.
  static Future<bool> initialize() async {
    if (_initialized) return true;

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );
      _initialized = true;
      return true;
    } catch (error, stackTrace) {
      debugPrint('FirebaseService.initialize skipped/failed: $error');
      debugPrint('$stackTrace');
      _initialized = false;
      return false;
    }
  }
}
