// mobile_flutter/lib/features/patient/data/models/vital_sign_model.dart
//
// ============================================================
// BUGS CORRIGÉS :
//
// BUG-1 [CRITIQUE] TypeError: _JsonMap is not a subtype of num?
//   FIX : _parseDouble() défensif + lecture de 'valeur' ET 'valeur_primaire'.
//
// BUG-2 [IMPORTANT] type_parametre vs type
//   FIX : lire json['type'] ?? json['type_parametre'] dans les deux cas.
//
// BUG-3 [IMPORTANT] niveau_alerte retourné comme objet Enum PHP sérialisé
//   FIX : extraction défensive de la valeur.
//
// BUG-4 [AMÉLIORATION] Gestion des valeurs null pour éviter les crashes
//   FIX : Suppression de _parseString (inutilisé)
// ============================================================

import 'package:equatable/equatable.dart';

class VitalSignModel extends Equatable {
  final String id;
  final String patientId;
  final String type;
  final String typeLabel;
  final double valeurPrimaire;
  final double? valeurSecondaire;
  final String unite;
  final String uniteLabel;
  final String niveauAlerte;
  final String source;
  final String? notes;
  final DateTime mesureA;

  const VitalSignModel({
    required this.id,
    required this.patientId,
    required this.type,
    this.typeLabel = '',
    required this.valeurPrimaire,
    this.valeurSecondaire,
    required this.unite,
    this.uniteLabel = '',
    this.niveauAlerte = 'normal',
    this.source = 'saisie_manuelle',
    this.notes,
    required this.mesureA,
  });

  // ── Accesseurs affichage ───────────────────────────────────────────────────

  String get displayTypeLabel {
    if (typeLabel.isNotEmpty) return typeLabel;
    switch (type) {
      case 'frequence_cardiaque':
        return 'Fréquence cardiaque';
      case 'tension_arterielle':
      case 'tension_systolique':
        return 'Tension artérielle';
      case 'temperature':
        return 'Température';
      case 'spo2':
        return 'Saturation O₂';
      case 'glycemie':
        return 'Glycémie';
      case 'poids':
        return 'Poids';
      case 'imc':
        return 'IMC';
      default:
        return type.replaceAll('_', ' ');
    }
  }

  String get displayUnite => unite;

  String get valeurAffichee {
    if ((type == 'tension_arterielle' || type == 'tension_systolique') &&
        valeurSecondaire != null) {
      return '${valeurPrimaire.toStringAsFixed(0)}/${valeurSecondaire!.toStringAsFixed(0)}';
    }
    if (valeurPrimaire == valeurPrimaire.roundToDouble()) {
      return valeurPrimaire.toStringAsFixed(0);
    }
    return valeurPrimaire.toStringAsFixed(1);
  }

  // ── Helpers de parsing défensifs ──────────────────────────────────────────

  /// Extrait un double depuis n'importe quel format
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    if (value is Map) {
      final inner = value['valeur'] ?? value['value'] ?? value['val'];
      return _parseDouble(inner);
    }
    return double.tryParse(value.toString()) ?? 0.0;
  }

  static double? _parseDoubleNullable(dynamic value) {
    if (value == null) return null;
    if (value is Map && value.isEmpty) return null;
    final result = _parseDouble(value);
    if (result == 0.0 && value is Map) return null;
    return result;
  }

  // ✅ _parseString SUPPRIMÉ car non utilisé

  // ── Désérialisation JSON ───────────────────────────────────────────────────

  factory VitalSignModel.fromJson(Map<String, dynamic> json) {
    // ── TYPE ────────────────────────────────────────────────────────────────
    final typeRaw = json['type'] ?? json['type_parametre'];
    String typeValue = '';
    String typeLabelValue = '';
    if (typeRaw is Map) {
      typeValue =
          typeRaw['value']?.toString() ?? typeRaw['valeur']?.toString() ?? '';
      typeLabelValue =
          typeRaw['libelle']?.toString() ??
          typeRaw['name']?.toString() ??
          typeValue;
    } else {
      typeValue = typeRaw?.toString() ?? '';
      typeLabelValue = json['libelle']?.toString() ?? typeValue;
    }

    // ── UNITÉ ─────────────────────────────────────────────────────────────
    final uniteRaw = json['unite'];
    String uniteValue = '';
    String uniteLabelValue = '';
    if (uniteRaw is Map) {
      uniteValue =
          uniteRaw['value']?.toString() ?? uniteRaw['valeur']?.toString() ?? '';
      uniteLabelValue = uniteRaw['libelle']?.toString() ?? uniteValue;
    } else {
      uniteValue = uniteRaw?.toString() ?? '';
      uniteLabelValue = json['unite_libelle']?.toString() ?? uniteValue;
    }

    // ── NIVEAU ALERTE ─────────────────────────────────────────────────────
    final niveauRaw = json['niveau_alerte'];
    String niveau = 'normal';
    if (niveauRaw is Map) {
      niveau =
          niveauRaw['value']?.toString() ??
          niveauRaw['valeur']?.toString() ??
          niveauRaw['name']?.toString() ??
          'normal';
    } else if (niveauRaw == 'aucune_donnee') {
      niveau = 'normal';
    } else {
      niveau = niveauRaw?.toString() ?? 'normal';
    }

    // ── VALEUR ─────────────────────────────────────────────────────────────
    final valeurPrimaire = _parseDouble(
      json['valeur_primaire'] ?? json['valeur'],
    );
    final valeurSecondaire = _parseDoubleNullable(json['valeur_secondaire']);

    // ── SOURCE ────────────────────────────────────────────────────────────
    final sourceRaw = json['source'];
    String sourceValue = 'saisie_manuelle';
    if (sourceRaw is Map) {
      sourceValue =
          sourceRaw['value']?.toString() ??
          sourceRaw['valeur']?.toString() ??
          'saisie_manuelle';
    } else {
      sourceValue = sourceRaw?.toString() ?? 'saisie_manuelle';
    }

    // ── DATE ──────────────────────────────────────────────────────────────
    DateTime mesureA;
    try {
      mesureA =
          DateTime.tryParse(json['mesure_a']?.toString() ?? '') ??
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now();
    } catch (e) {
      mesureA = DateTime.now();
    }

    return VitalSignModel(
      id: json['id']?.toString() ?? '',
      patientId:
          json['patient_id']?.toString() ?? json['patientId']?.toString() ?? '',
      type: typeValue,
      typeLabel: typeLabelValue,
      valeurPrimaire: valeurPrimaire,
      valeurSecondaire: valeurSecondaire,
      unite: uniteValue,
      uniteLabel: uniteLabelValue,
      niveauAlerte: niveau,
      source: sourceValue,
      notes: json['notes']?.toString(),
      mesureA: mesureA,
    );
  }

  Map<String, dynamic> toJson() => {
    if (id.isNotEmpty) 'id': id,
    'patient_id': patientId,
    'type': type,
    'valeur': valeurPrimaire,
    'valeur_primaire': valeurPrimaire,
    if (valeurSecondaire != null) 'valeur_secondaire': valeurSecondaire,
    'unite': unite,
    'niveau_alerte': niveauAlerte,
    'source': source,
    if (notes != null && notes!.isNotEmpty) 'notes': notes,
    'mesure_a': mesureA.toIso8601String(),
  };

  VitalSignModel copyWith({
    String? id,
    String? patientId,
    String? type,
    String? typeLabel,
    double? valeurPrimaire,
    double? valeurSecondaire,
    String? unite,
    String? uniteLabel,
    String? niveauAlerte,
    String? source,
    String? notes,
    DateTime? mesureA,
  }) {
    return VitalSignModel(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      type: type ?? this.type,
      typeLabel: typeLabel ?? this.typeLabel,
      valeurPrimaire: valeurPrimaire ?? this.valeurPrimaire,
      valeurSecondaire: valeurSecondaire ?? this.valeurSecondaire,
      unite: unite ?? this.unite,
      uniteLabel: uniteLabel ?? this.uniteLabel,
      niveauAlerte: niveauAlerte ?? this.niveauAlerte,
      source: source ?? this.source,
      notes: notes ?? this.notes,
      mesureA: mesureA ?? this.mesureA,
    );
  }

  @override
  List<Object?> get props => [
    id,
    patientId,
    type,
    typeLabel,
    valeurPrimaire,
    valeurSecondaire,
    unite,
    niveauAlerte,
    source,
    mesureA,
  ];
}
