import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, kReleaseMode, TargetPlatform;

class AppConstants {
  AppConstants._();

  /// Debug builds target a local server. Releases require an explicit HTTPS API.
  static String get baseUrl => resolveApiUrl(
    const String.fromEnvironment('API_URL'),
    release: kReleaseMode,
    androidEmulator: defaultTargetPlatform == TargetPlatform.android && !kIsWeb,
  );

  static String resolveApiUrl(
    String input, {
    required bool release,
    required bool androidEmulator,
  }) {
    final value = input.trim();
    if (value.isEmpty && !release) {
      final host = androidEmulator ? '10.0.2.2' : '127.0.0.1';
      return 'http://$host:8000/api/';
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.scheme != 'https' && (release || uri.scheme != 'http')) ||
        !RegExp(r'/api/?$').hasMatch(uri.path)) {
      throw StateError(
        'Set API_URL to the API root ending in /api/ (HTTPS required for release).',
      );
    }
    return value.endsWith('/') ? value : '$value/';
  }

  // ── Endpoints ────────────────────────────────────────────────────────────────
  // IMPORTANT : Ces constantes NE doivent PAS commencer par '/' car baseUrl se
  // termine déjà par '/'.
  static const String loginEndpoint = 'auth/connexion';
  static const String registerEndpoint = 'auth/inscription';
  static const String logoutEndpoint = 'auth/deconnexion';
  static const String meEndpoint = 'auth/moi';
  static const String motDePasseOublieEndpoint = 'auth/mot-de-passe-oublie';
  static const String reinitMotDePasseEndpoint =
      'auth/reinitialiser-mot-de-passe';
  static const String changerMotDePasseEndpoint = 'auth/changer-mot-de-passe';

  // Notifications
  static const String notificationsConfigEndpoint =
      'notifications/configuration';
  static const String notificationsTesterCanalEndpoint =
      'notifications/tester-canal';

  // ── Storage ──────────────────────────────────────────────────────────────────

  static const String tokenKey = 'auth_token';

  // ── Device ──────────────────────────────────────────────────────────────────

  static const String deviceName = 'Flutter';

  // ── Timeouts ─────────────────────────────────────────────────────────────────

  static const int connectTimeout = 60000; // 60 secondes
  static const int receiveTimeout = 60000; // 60 secondes
  static const int sendTimeout = 60000; // 60 secondes

  // ── Roles ───────────────────────────────────────────────────────────────────

  static const String roleAdmin = 'admin';
  static const String roleMedecin = 'medecin';
  static const String rolePatient = 'patient';
  static const String roleFamille = 'famille';

  // ── Pagination ───────────────────────────────────────────────────────────────

  static const int defaultParPage = 20;
}
