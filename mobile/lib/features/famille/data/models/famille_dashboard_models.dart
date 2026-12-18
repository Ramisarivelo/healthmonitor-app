import 'package:flutter/material.dart';

class AlerteFamilleModel {
  final String id;
  final String patientId;
  final String patientNom;
  final String type;
  final String message;
  final DateTime createdAt;
  final bool vue;

  const AlerteFamilleModel({
    required this.id,
    required this.patientId,
    required this.patientNom,
    required this.type,
    required this.message,
    required this.createdAt,
    required this.vue,
  });

  factory AlerteFamilleModel.fromJson(Map<String, dynamic> json) {
    return AlerteFamilleModel(
      id: json['id']?.toString() ?? '',
      patientId: json['patient_id']?.toString() ?? '',
      patientNom: json['patient_nom']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      vue: json['vue'] == true || json['vue'] == 1,
    );
  }

  Color get couleur {
    if (type == 'urgent') return Colors.red;
    if (type == 'warning') return Colors.orange;
    return Colors.blue;
  }

  IconData get icone {
    if (type == 'urgent') return Icons.emergency_rounded;
    if (type == 'warning') return Icons.warning_amber_rounded;
    return Icons.info_outline_rounded;
  }

  String get tempsRelatif {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes}min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    return 'Il y a ${diff.inDays}j';
  }
}

class ConstanteSuiviModel {
  final String valeur;
  final String unite;
  final String label;
  final Color couleurStatut;
  final IconData icone;

  const ConstanteSuiviModel({
    required this.valeur,
    required this.unite,
    required this.label,
    required this.couleurStatut,
    required this.icone,
  });

  factory ConstanteSuiviModel.fromJson(Map<String, dynamic> json) {
    // Default values mapping based on type or label if you like,
    // but typically passed from API. For now we will safely parse.
    String lbl = json['label']?.toString() ?? '';
    Color color = Colors.green;
    IconData icon = Icons.monitor_heart;

    if (json['statut'] == 'urgent') {
      color = Colors.red;
    } else if (json['statut'] == 'warning') {
      color = Colors.orange;
    }

    return ConstanteSuiviModel(
      valeur: json['valeur']?.toString() ?? '',
      unite: json['unite']?.toString() ?? '',
      label: lbl,
      couleurStatut: color,
      icone: icon,
    );
  }
}

class PatientSuiviModel {
  final String id;
  final String nomComplet;
  final String lienLabel;
  final String statutSante;
  final bool estEnUrgence;
  final bool estEnWarning;
  final double scoreSante;
  final int nbAlertesActives;
  final List<ConstanteSuiviModel> dernieresConstantes;
  final String? nomMedecin;
  final String? telephoneMedecin;
  final DateTime? derniereMesureA;

  const PatientSuiviModel({
    required this.id,
    required this.nomComplet,
    required this.lienLabel,
    required this.statutSante,
    required this.estEnUrgence,
    required this.estEnWarning,
    required this.scoreSante,
    required this.nbAlertesActives,
    required this.dernieresConstantes,
    this.nomMedecin,
    this.telephoneMedecin,
    this.derniereMesureA,
  });

  String get initiales {
    if (nomComplet.isEmpty) return '?';
    final parts = nomComplet.trim().split(' ');
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0]
        .substring(0, 2 < parts[0].length ? 2 : parts[0].length)
        .toUpperCase();
  }

  factory PatientSuiviModel.fromJson(Map<String, dynamic> json) {
    var constantesList = json['dernieres_constantes'] as List<dynamic>? ?? [];
    List<ConstanteSuiviModel> constantes = constantesList
        .map((e) => ConstanteSuiviModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return PatientSuiviModel(
      id: json['id']?.toString() ?? '',
      nomComplet: json['nom_complet']?.toString() ?? '',
      lienLabel: json['lien_label']?.toString() ?? '',
      statutSante: json['statut_sante']?.toString() ?? 'normal',
      estEnUrgence:
          json['est_en_urgence'] == true || json['est_en_urgence'] == 1,
      estEnWarning:
          json['est_en_warning'] == true || json['est_en_warning'] == 1,
      scoreSante: (json['score_sante'] as num?)?.toDouble() ?? 100.0,
      nbAlertesActives: (json['nb_alertes_actives'] as num?)?.toInt() ?? 0,
      dernieresConstantes: constantes,
      nomMedecin: json['nom_medecin']?.toString(),
      telephoneMedecin: json['telephone_medecin']?.toString(),
      derniereMesureA: json['derniere_mesure_a'] != null
          ? DateTime.tryParse(json['derniere_mesure_a'].toString())
          : null,
    );
  }
}
