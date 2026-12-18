import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Client settings only. Never pass an Admin SDK key to a mobile build.
abstract final class PushConfig {
  static const _requested = bool.fromEnvironment('ENABLE_FCM');
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _sender = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _project = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const vapidKey = String.fromEnvironment('FCM_VAPID_KEY');

  static bool ready = false;

  static bool get enabled =>
      _requested &&
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _sender.isNotEmpty &&
      _project.isNotEmpty &&
      (kIsWeb
          ? vapidKey.isNotEmpty
          : defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS);

  static const options = FirebaseOptions(
    apiKey: _apiKey,
    appId: _appId,
    messagingSenderId: _sender,
    projectId: _project,
  );
}
