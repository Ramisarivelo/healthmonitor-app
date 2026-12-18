class ParametreVitalModel {
  final String? id;
  final String patientId;
  final String type;
  final double valeurPrimaire;
  final double? valeurSecondaire;
  final String unite;
  final String niveauAlerte;
  final String source;
  final String? notes;
  final DateTime mesureA;

  ParametreVitalModel({
    this.id,
    required this.patientId,
    required this.type,
    required this.valeurPrimaire,
    this.valeurSecondaire,
    required this.unite,
    this.niveauAlerte = 'normal',
    this.source = 'saisie_manuelle',
    this.notes,
    required this.mesureA,
  });

  factory ParametreVitalModel.fromJson(Map<String, dynamic> json) {
    // Extraction robuste des champs imbriqués
    final type = _extractString(json['type'] ?? json['type_parametre']);
    final unite = _extractString(json['unite']);
    final niveau = _extractString(json['niveau_alerte'], 'normal');
    final source = _extractString(json['source'], 'saisie_manuelle');

    final timestamp = json['mesure_a'] ?? json['created_at'];
    final mesureA = DateTime.tryParse(timestamp?.toString() ?? '');
    if (mesureA == null) {
      throw const FormatException('Horodatage de mesure invalide.');
    }

    return ParametreVitalModel(
      id: json['id']?.toString(),
      patientId:
          json['patient_id']?.toString() ?? json['patientId']?.toString() ?? '',
      type: type,
      valeurPrimaire: _parseDouble(json['valeur_primaire'] ?? json['valeur']),
      valeurSecondaire: _parseDoubleNullable(json['valeur_secondaire']),
      unite: unite,
      niveauAlerte: niveau,
      source: source,
      notes: json['notes'] is Map
          ? _extractString(json['notes'])
          : json['notes']?.toString(),
      mesureA: mesureA,
    );
  }

  static String _extractString(dynamic value, [String defaultValue = '']) {
    if (value == null) return defaultValue;
    if (value is Map) {
      return value['valeur']?.toString() ??
          value['libelle']?.toString() ??
          value['name']?.toString() ??
          defaultValue;
    }
    return value.toString();
  }

  static double _parseDouble(dynamic value) {
    final parsed = double.tryParse(value?.toString() ?? '');
    if (parsed == null || !parsed.isFinite) {
      throw const FormatException('Valeur de mesure invalide.');
    }
    return parsed;
  }

  static double? _parseDoubleNullable(dynamic value) =>
      value == null ? null : _parseDouble(value);

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'patient_id': patientId,
      'type': type,
      'valeur_primaire': valeurPrimaire,
      if (valeurSecondaire != null) 'valeur_secondaire': valeurSecondaire,
      'unite': unite,
      'niveau_alerte': niveauAlerte,
      'source': source,
      if (notes != null) 'notes': notes,
      'mesure_a': mesureA.toUtc().toIso8601String(),
    };
  }

  ParametreVitalModel copyWith({
    String? id,
    String? patientId,
    String? type,
    double? valeurPrimaire,
    double? valeurSecondaire,
    String? unite,
    String? niveauAlerte,
    String? source,
    String? notes,
    DateTime? mesureA,
  }) {
    return ParametreVitalModel(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      type: type ?? this.type,
      valeurPrimaire: valeurPrimaire ?? this.valeurPrimaire,
      valeurSecondaire: valeurSecondaire ?? this.valeurSecondaire,
      unite: unite ?? this.unite,
      niveauAlerte: niveauAlerte ?? this.niveauAlerte,
      source: source ?? this.source,
      notes: notes ?? this.notes,
      mesureA: mesureA ?? this.mesureA,
    );
  }
}
