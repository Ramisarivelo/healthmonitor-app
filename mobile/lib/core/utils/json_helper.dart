// lib/core/utils/json_helper.dart
//
// ════════════════════════════════════════════════════════════════════════════
// JsonHelper — Utilitaire de parsing JSON défensif
//
// OBJECTIF : Centraliser la gestion des cas problématiques :
//   1. BackedEnum Laravel sérialisé comme {"value":"x","name":"X"} ou String
//   2. Valeurs numériques parfois retournées comme String
//   3. Champs null ou absents
//   4. Listes vides vs null
//   5. Dates malformées
// ════════════════════════════════════════════════════════════════════════════

class JsonHelper {
  JsonHelper._(); // Classe utilitaire, pas d'instanciation

  // ──────────────────────────────────────────────────────────────────────────
  // ENUM PARSING
  // Laravel BackedEnum peut être sérialisé de plusieurs façons :
  //   - String brute :  "normal"
  //   - Objet complet : {"value":"normal","name":"NORMAL"}
  //   - Objet FR :      {"valeur":"normal","libelle":"Normal"}
  // ──────────────────────────────────────────────────────────────────────────

  /// Extrait la valeur string d'un enum (Map ou String).
  /// Retourne [fallback] si la valeur est null ou non parsable.
  static String parseEnumString(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;
    if (value is String) return value.isNotEmpty ? value : fallback;
    if (value is Map) {
      return value['value']?.toString() ??
          value['valeur']?.toString() ??
          value['name']?.toString() ??
          fallback;
    }
    return value.toString();
  }

  /// Version nullable — retourne null si la valeur est absent/null.
  static String? parseEnumStringNullable(dynamic value) {
    if (value == null) return null;
    if (value is String) return value.isNotEmpty ? value : null;
    if (value is Map) {
      final v =
          value['value']?.toString() ??
          value['valeur']?.toString() ??
          value['name']?.toString();
      return v?.isNotEmpty == true ? v : null;
    }
    return value.toString();
  }

  // ──────────────────────────────────────────────────────────────────────────
  // NUMERIC PARSING
  // ──────────────────────────────────────────────────────────────────────────

  /// Convertit une valeur en double (retourne 0.0 si échec).
  static double parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    if (value is Map) {
      // Cas d'un objet "valeur" imbriqué
      final inner = value['valeur'] ?? value['value'] ?? value['val'];
      if (inner != null) return parseDouble(inner);
      return 0.0;
    }
    return double.tryParse(value.toString()) ?? 0.0;
  }

  /// Convertit en double nullable.
  static double? parseDoubleNullable(dynamic value) {
    if (value == null) return null;
    if (value is Map && value.isEmpty) return null;
    final result = parseDouble(value);
    // Si c'était un Map vide, retourner null
    if (result == 0.0 && value is Map) return null;
    return result;
  }

  /// Convertit en int (retourne 0 si échec).
  static int parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  /// Convertit en int nullable.
  static int? parseIntNullable(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  // ──────────────────────────────────────────────────────────────────────────
  // STRING PARSING
  // ──────────────────────────────────────────────────────────────────────────

  /// Retourne une String (non null).
  static String parseString(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;
    return value.toString();
  }

  /// Retourne une String nullable.
  static String? parseStringNullable(dynamic value) {
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isNotEmpty ? s : null;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // MAP / LIST PARSING
  // ──────────────────────────────────────────────────────────────────────────

  /// Retourne un Map<String, dynamic> ou null.
  static Map<String, dynamic>? parseMap(dynamic value) {
    if (value == null) return null;
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  /// Retourne une List ou liste vide.
  static List<dynamic> parseList(dynamic value) {
    if (value == null) return [];
    if (value is List) return value;
    if (value is Map && value['data'] is List) return value['data'] as List;
    return [];
  }

  // ──────────────────────────────────────────────────────────────────────────
  // DATE PARSING
  // ──────────────────────────────────────────────────────────────────────────

  /// Parse une date ISO 8601, retourne DateTime.now() si échec.
  static DateTime parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    try {
      return DateTime.parse(value.toString());
    } catch (_) {
      return DateTime.now();
    }
  }

  /// Parse une date nullable.
  static DateTime? parseDateTimeNullable(dynamic value) {
    if (value == null) return null;
    try {
      return DateTime.tryParse(value.toString());
    } catch (_) {
      return null;
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // BOOL PARSING
  // ──────────────────────────────────────────────────────────────────────────

  /// Parse un booléen depuis bool, int (0/1), ou String.
  static bool parseBool(dynamic value, [bool fallback = false]) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return fallback;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // JSON SANITIZATION — Clé pour résoudre le FormatSyntaxError
  // ──────────────────────────────────────────────────────────────────────────

  /// Nettoie une String JSON brute avant parsing :
  ///   - Supprime BOM (Byte Order Mark)
  ///   - Supprime les caractères NUL (\x00)
  ///   - Tronque après le dernier `}` ou `]` valide
  ///     (cas Laravel Debugbar qui ajoute du HTML après le JSON)
  static String sanitizeJsonString(String raw) {
    // Supprimer BOM UTF-8
    String s = raw.replaceAll('\uFEFF', '');

    // Supprimer caractères NUL
    s = s.replaceAll('\x00', '');

    // Trouver la fin du JSON valide (dernier } ou ] de niveau racine)
    // Cas : Laravel Debugbar ajoute du HTML après le JSON
    final trimmed = s.trimRight();
    if (trimmed.endsWith('}') || trimmed.endsWith(']')) {
      return trimmed;
    }

    // Chercher la position du dernier } ou ] et tronquer
    final lastBrace = trimmed.lastIndexOf('}');
    final lastBracket = trimmed.lastIndexOf(']');
    final lastValid = lastBrace > lastBracket ? lastBrace : lastBracket;

    if (lastValid > 0 && lastValid < trimmed.length - 1) {
      return trimmed.substring(0, lastValid + 1);
    }

    return s;
  }
}
