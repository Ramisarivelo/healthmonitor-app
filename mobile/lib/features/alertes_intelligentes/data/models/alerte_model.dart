// mobile_flutter/lib/features/alertes_intelligentes/data/models/alerte_model.dart
//
// ============================================================
// CORRECTIONS APPLIQUÉES :
//
// BUG-ALERTE-01 [CRITIQUE] — TypeError: type 'List<dynamic>' is not a subtype
//   of type 'Map<String, dynamic>?' → Utilisation de JsonHelper.
// BUG-ALERTE-02 [IMPORTANT] — transitionsAutorisees est une List<Map>
// BUG-ALERTE-03 [IMPORTANT] — NiveauAlerte.fromString ne gérait pas 'avertissement'
// ============================================================

import 'package:flutter/material.dart';
import '../../../../core/utils/json_helper.dart';

enum NiveauAlerte {
  normal,
  warning,
  urgent,
  critique;

  // ✅ BUG-ALERTE-03 FIX : Ajout de 'avertissement' dans la liste des valeurs reconnues
  factory NiveauAlerte.fromString(String value) {
    switch (value.toLowerCase().trim()) {
      case 'normal':
        return NiveauAlerte.normal;
      case 'avertissement': // ✅ CORRECTIF : ajout de la valeur réelle du backend
      case 'warning':
        return NiveauAlerte.warning;
      case 'urgent':
      case 'urgence': // Alias FR
        return NiveauAlerte.urgent;
      case 'critique':
        return NiveauAlerte.critique;
      default:
        return NiveauAlerte.normal;
    }
  }

  String get value {
    switch (this) {
      case NiveauAlerte.normal:
        return 'normal';
      case NiveauAlerte.warning:
        return 'avertissement';
      case NiveauAlerte.urgent:
        return 'urgence';
      case NiveauAlerte.critique:
        return 'critique';
    }
  }

  Color get color {
    switch (this) {
      case NiveauAlerte.normal:
        return const Color(0xFF4CAF50);
      case NiveauAlerte.warning:
        return const Color(0xFFFF9800);
      case NiveauAlerte.urgent:
        return const Color(0xFFF44336);
      case NiveauAlerte.critique:
        return const Color(0xFF9C27B0);
    }
  }

  String get label {
    switch (this) {
      case NiveauAlerte.normal:
        return 'Normal';
      case NiveauAlerte.warning:
        return 'Avertissement';
      case NiveauAlerte.urgent:
        return 'Urgence';
      case NiveauAlerte.critique:
        return 'Critique';
    }
  }
}

enum StatutAlerte {
  generee,
  envoyee,
  acquittee,
  resolue,
  fauxPositif;

  factory StatutAlerte.fromString(String value) {
    switch (value.toLowerCase().trim()) {
      case 'generee':
        return StatutAlerte.generee;
      case 'envoyee':
        return StatutAlerte.envoyee;
      case 'acquittee':
        return StatutAlerte.acquittee;
      case 'resolue':
        return StatutAlerte.resolue;
      case 'faux_positif':
        return StatutAlerte.fauxPositif;
      default:
        return StatutAlerte.generee;
    }
  }

  String get value {
    switch (this) {
      case StatutAlerte.generee:
        return 'generee';
      case StatutAlerte.envoyee:
        return 'envoyee';
      case StatutAlerte.acquittee:
        return 'acquittee';
      case StatutAlerte.resolue:
        return 'resolue';
      case StatutAlerte.fauxPositif:
        return 'faux_positif';
    }
  }
}

class AlerteModel {
  final String id;
  final String patientId;
  final String patientNom;
  final String constante;
  final double valeur;
  final String message;
  final NiveauAlerte niveau;
  final StatutAlerte statut;
  final DateTime dateCreation;
  final String? notes;
  final List<String> transitionsAutorisees;

  AlerteModel({
    required this.id,
    required this.patientId,
    required this.patientNom,
    required this.constante,
    required this.valeur,
    required this.message,
    required this.niveau,
    required this.statut,
    required this.dateCreation,
    this.notes,
    required this.transitionsAutorisees,
  });

  // ✅ BUG-ALERTE-01 & BUG-ALERTE-02 FIX : Utilisation de JsonHelper
  factory AlerteModel.fromJson(Map<String, dynamic> json) {
    // ✅ BUG-ALERTE-02 FIX : transitions_autorisees est une List<Map> côté backend
    List<String> transitions = [];
    final rawTransitions =
        json['transitions_autorisees'] ??
        json['statut']?['transitions_autorisees'];

    if (rawTransitions is List) {
      for (final t in rawTransitions) {
        if (t is Map) {
          // Format Map : {"valeur": "acquittee", "libelle": "Acquittée"}
          final v = JsonHelper.parseStringNullable(t['valeur'] ?? t['value']);
          if (v != null) transitions.add(v);
        } else if (t is String) {
          // Format simple string (rétrocompatibilité)
          transitions.add(t);
        }
      }
    }

    return AlerteModel(
      id: JsonHelper.parseString(json['id']),
      patientId: JsonHelper.parseString(json['patient_id']),
      patientNom: JsonHelper.parseString(json['patient_nom'], 'Inconnu'),
      constante: JsonHelper.parseString(json['constante']),
      valeur: JsonHelper.parseDouble(json['valeur']),
      message: JsonHelper.parseString(json['message']),
      // ✅ BUG-ALERTE-01 FIX : niveau peut être Map ou String
      niveau: NiveauAlerte.fromString(
        JsonHelper.parseEnumString(json['niveau'], 'normal'),
      ),
      statut: StatutAlerte.fromString(
        JsonHelper.parseEnumString(json['statut'], 'generee'),
      ),
      dateCreation:
          JsonHelper.parseDateTimeNullable(
            json['generee_a'] ?? json['created_at'],
          ) ??
          DateTime.now(),
      notes: JsonHelper.parseStringNullable(json['notes']),
      transitionsAutorisees: transitions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      'patient_nom': patientNom,
      'constante': constante,
      'valeur': valeur,
      'message': message,
      'niveau': niveau.value,
      'statut': statut.value,
      'created_at': dateCreation.toIso8601String(),
      'notes': notes,
      'transitions_autorisees': transitionsAutorisees,
    };
  }

  AlerteModel copyWith({
    String? id,
    String? patientId,
    String? patientNom,
    String? constante,
    double? valeur,
    String? message,
    NiveauAlerte? niveau,
    StatutAlerte? statut,
    DateTime? dateCreation,
    String? notes,
    List<String>? transitionsAutorisees,
  }) {
    return AlerteModel(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      patientNom: patientNom ?? this.patientNom,
      constante: constante ?? this.constante,
      valeur: valeur ?? this.valeur,
      message: message ?? this.message,
      niveau: niveau ?? this.niveau,
      statut: statut ?? this.statut,
      dateCreation: dateCreation ?? this.dateCreation,
      notes: notes ?? this.notes,
      transitionsAutorisees:
          transitionsAutorisees ?? this.transitionsAutorisees,
    );
  }

  @override
  String toString() {
    return 'AlerteModel{id: $id, patient: $patientNom, constante: $constante, '
        'valeur: $valeur, niveau: ${niveau.label}, statut: ${statut.value}}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AlerteModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
