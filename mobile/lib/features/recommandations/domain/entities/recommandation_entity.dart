// lib/features/recommandations/domain/entities/recommandation_entity.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIONS APPLIQUÉES
// ════════════════════════════════════════════════════════════════════════════
//
// ERR-02 [CRITIQUE] — fromJson manquant pour UtilisateurMini
//   FIX : factory UtilisateurMini.fromJson() ajouté + parsing défensif.
//
// BUG-REC-01 — Parsing robuste des enums (statut, type, priorite)
//   FIX : JsonHelper.parseEnumString() + normalize().
//
// BUG-REC-02 — Dates avec tryParse → plus de crash sur dates malformées.
//   FIX : JsonHelper.parseDateTimeNullable() partout.
//
// BUG-REC-03 [NOUVEAU] — patient_id et medecin_id peuvent être dans l'objet
//   imbriqué ou à la racine.
//   FIX : Extraction avec fallback.
// ════════════════════════════════════════════════════════════════════════════

import 'package:equatable/equatable.dart';
import '../../../../core/utils/json_helper.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  TYPES / CONSTANTS
// ─────────────────────────────────────────────────────────────────────────────

class RecommandationTypes {
  static const String medicament = 'medicament';
  static const String examen = 'examen';
  static const String suivi = 'suivi';
  static const String hygiene = 'hygiene';
  static const String alimentation = 'alimentation';
  static const String activite = 'activite';
  static const String autre = 'autre';

  static const List<String> values = [
    medicament,
    examen,
    suivi,
    hygiene,
    alimentation,
    activite,
    autre,
  ];

  static String label(String type) {
    switch (type) {
      case medicament:
        return '💊 Médicament';
      case examen:
        return '🔬 Examen';
      case suivi:
        return '📋 Suivi';
      case hygiene:
        return '🧼 Hygiène';
      case alimentation:
        return '🥗 Alimentation';
      case activite:
        return '🏃 Activité';
      default:
        return '📌 Autre';
    }
  }

  static bool isValid(String type) => values.contains(type);

  static String normalize(String type) {
    final normalized = type.toLowerCase().trim();
    if (values.contains(normalized)) return normalized;
    const mapping = {
      'médicament': medicament,
      'medoc': medicament,
      'exam': examen,
      'analyse': examen,
      'hygiène': hygiene,
      'activité': activite,
    };
    return mapping[normalized] ?? autre;
  }
}

class RecommandationPriorites {
  static const String basse = 'basse';
  static const String normale = 'normale';
  static const String haute = 'haute';
  static const String urgente = 'urgente';

  static const List<String> values = [basse, normale, haute, urgente];

  static String label(String priorite) {
    switch (priorite) {
      case basse:
        return 'Basse';
      case normale:
        return 'Normale';
      case haute:
        return 'Haute';
      case urgente:
        return '⚠️ Urgente';
      default:
        return 'Normale';
    }
  }

  static int priorityOrder(String priorite) {
    switch (priorite) {
      case urgente:
        return 1;
      case haute:
        return 2;
      case normale:
        return 3;
      case basse:
        return 4;
      default:
        return 5;
    }
  }

  static bool isValid(String priorite) => values.contains(priorite);

  static String normalize(String priorite) {
    final normalized = priorite.toLowerCase().trim();
    if (values.contains(normalized)) return normalized;
    const mapping = {
      'urgent': urgente,
      'high': haute,
      'normal': normale,
      'low': basse,
    };
    return mapping[normalized] ?? normale;
  }
}

class RecommandationStatuts {
  static const String envoyee = 'envoyee';
  static const String vue = 'vue';
  static const String acceptee = 'acceptee';
  static const String refusee = 'refusee';
  static const String realisee = 'realisee';
  static const String expiree = 'expiree';

  static const List<String> values = [
    envoyee,
    vue,
    acceptee,
    refusee,
    realisee,
    expiree,
  ];

  static String label(String statut) {
    switch (statut) {
      case envoyee:
        return '📨 Envoyée';
      case vue:
        return '👁️ Vue';
      case acceptee:
        return '✅ Acceptée';
      case refusee:
        return '❌ Refusée';
      case realisee:
        return '✔️ Réalisée';
      case expiree:
        return '⏰ Expirée';
      default:
        return statut;
    }
  }

  static bool isActive(String statut) =>
      [envoyee, vue, acceptee].contains(statut);

  static bool isFinal(String statut) =>
      [refusee, realisee, expiree].contains(statut);

  static List<String> transitionsAutorisees(String statut) {
    switch (statut) {
      case envoyee:
        return [vue, acceptee, refusee, realisee];
      case vue:
        return [acceptee, refusee, realisee];
      case acceptee:
        return [realisee, refusee];
      default:
        return [];
    }
  }

  static bool isValid(String statut) => values.contains(statut);

  static String normalize(String statut) {
    final normalized = statut.toLowerCase().trim();
    if (values.contains(normalized)) return normalized;
    const mapping = {
      'sent': envoyee,
      'viewed': vue,
      'accepted': acceptee,
      'refused': refusee,
      'rejected': refusee,
      'completed': realisee,
      'done': realisee,
      'expired': expiree,
    };
    return mapping[normalized] ?? envoyee;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  ENTITY : UTILISATEUR MINI
// ─────────────────────────────────────────────────────────────────────────────

class UtilisateurMini extends Equatable {
  final String id;
  final String nomComplet;
  final String email;
  final String? photoProfil;
  final String? specialite; // Pour les médecins

  const UtilisateurMini({
    required this.id,
    required this.nomComplet,
    required this.email,
    this.photoProfil,
    this.specialite,
  });

  // ✅ ERR-02 FIX : fromJson ajouté + parsing défensif
  factory UtilisateurMini.fromJson(Map<String, dynamic> json) {
    // nom_complet peut être absent → construire depuis prenom + nom
    String nomComplet = json['nom_complet']?.toString() ?? '';
    if (nomComplet.isEmpty) {
      final prenom = json['prenom']?.toString() ?? '';
      final nom = json['nom']?.toString() ?? '';
      nomComplet = '$prenom $nom'.trim();
    }

    return UtilisateurMini(
      id: json['id']?.toString() ?? '',
      nomComplet: nomComplet.isNotEmpty ? nomComplet : 'Utilisateur',
      email: json['email']?.toString() ?? '',
      photoProfil: json['photo_profil']?.toString(),
      specialite: json['specialite']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nom_complet': nomComplet,
    'email': email,
    if (photoProfil != null) 'photo_profil': photoProfil,
    if (specialite != null) 'specialite': specialite,
  };

  @override
  List<Object?> get props => [id, nomComplet, email, photoProfil];
}

// ─────────────────────────────────────────────────────────────────────────────
//  ENTITY : RECOMMANDATION
// ─────────────────────────────────────────────────────────────────────────────

class RecommandationEntity extends Equatable {
  final String id;
  final String patientId;
  final String medecinId;

  final String titre;
  final String description;

  final String type;
  final String priorite;
  final String statut;

  final DateTime? dateRecommandation;
  final DateTime? dateEcheance;
  final int? joursRestants;
  final bool estExpiree;

  final String? notes;
  final String? motifRefus;

  final DateTime? vueA;
  final DateTime? accepteeA;
  final DateTime? refuseeA;
  final DateTime? realiseeA;

  final UtilisateurMini? medecin;
  final UtilisateurMini? patient;

  final DateTime createdAt;
  final DateTime updatedAt;

  const RecommandationEntity({
    required this.id,
    required this.patientId,
    required this.medecinId,
    required this.titre,
    required this.description,
    required this.type,
    required this.priorite,
    required this.statut,
    this.dateRecommandation,
    this.dateEcheance,
    this.joursRestants,
    this.estExpiree = false,
    this.notes,
    this.motifRefus,
    this.vueA,
    this.accepteeA,
    this.refuseeA,
    this.realiseeA,
    this.medecin,
    this.patient,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── Accesseurs ────────────────────────────────────────────────────────────

  String get typeLabel => RecommandationTypes.label(type);
  String get prioriteLabel => RecommandationPriorites.label(priorite);
  String get statutLabel => RecommandationStatuts.label(statut);
  bool get estActive => RecommandationStatuts.isActive(statut);
  bool get estFinal => RecommandationStatuts.isFinal(statut);
  bool get estUrgente => priorite == RecommandationPriorites.urgente;
  List<String> get transitionsAutorisees =>
      RecommandationStatuts.transitionsAutorisees(statut);

  bool get peutVoir =>
      statut == RecommandationStatuts.envoyee ||
      statut == RecommandationStatuts.vue;

  bool get peutAccepter =>
      statut == RecommandationStatuts.envoyee ||
      statut == RecommandationStatuts.vue;

  bool get peutRefuser =>
      statut == RecommandationStatuts.envoyee ||
      statut == RecommandationStatuts.vue ||
      statut == RecommandationStatuts.acceptee;

  bool get peutRealiser => statut == RecommandationStatuts.acceptee;

  String get medecinNom => medecin?.nomComplet ?? 'Médecin inconnu';
  String get patientNom => patient?.nomComplet ?? 'Patient inconnu';

  bool get estEcheue {
    if (dateEcheance == null) return false;
    return DateTime.now().isAfter(dateEcheance!);
  }

  int? get joursRestantsCalcules {
    if (dateEcheance == null) return null;
    final difference = dateEcheance!.difference(DateTime.now()).inDays;
    return difference < 0 ? 0 : difference;
  }

  // ── Factory fromJson ──────────────────────────────────────────────────────

  factory RecommandationEntity.fromJson(Map<String, dynamic> json) {
    // ── Parse médecin ───────────────────────────────────────────────────────
    UtilisateurMini? medecin;
    final medecinRaw = json['medecin'];
    if (medecinRaw is Map) {
      try {
        medecin = UtilisateurMini.fromJson(
          Map<String, dynamic>.from(medecinRaw),
        );
      } catch (_) {}
    }

    // ── Parse patient ───────────────────────────────────────────────────────
    UtilisateurMini? patient;
    final patientRaw = json['patient'];
    if (patientRaw is Map) {
      try {
        patient = UtilisateurMini.fromJson(
          Map<String, dynamic>.from(patientRaw),
        );
      } catch (_) {}
    }

    // ── BUG-REC-01 : Parsing robuste des enums ─────────────────────────────
    final statutRaw = JsonHelper.parseEnumString(json['statut'], 'envoyee');
    final statut = RecommandationStatuts.normalize(statutRaw);

    final typeRaw = JsonHelper.parseEnumString(json['type'], 'autre');
    final type = RecommandationTypes.normalize(typeRaw);

    final prioriteRaw = JsonHelper.parseEnumString(json['priorite'], 'normale');
    final priorite = RecommandationPriorites.normalize(prioriteRaw);

    // ── BUG-REC-03 : patient_id / medecin_id avec fallback ─────────────────
    final patientId =
        json['patient_id']?.toString() ??
        (patientRaw is Map ? patientRaw['id']?.toString() : null) ??
        '';
    final medecinId =
        json['medecin_id']?.toString() ??
        (medecinRaw is Map ? medecinRaw['id']?.toString() : null) ??
        '';

    // ── BUG-REC-02 : Dates avec tryParse ───────────────────────────────────
    return RecommandationEntity(
      id: json['id']?.toString() ?? '',
      patientId: patientId,
      medecinId: medecinId,
      titre: json['titre']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      type: type,
      priorite: priorite,
      statut: statut,
      dateRecommandation: JsonHelper.parseDateTimeNullable(
        json['date_recommandation'],
      ),
      dateEcheance: JsonHelper.parseDateTimeNullable(json['date_echeance']),
      joursRestants: JsonHelper.parseIntNullable(json['jours_restants']),
      estExpiree: JsonHelper.parseBool(json['est_expiree']),
      notes: json['notes']?.toString(),
      motifRefus: json['motif_refus']?.toString(),
      vueA: JsonHelper.parseDateTimeNullable(json['vue_a']),
      accepteeA: JsonHelper.parseDateTimeNullable(json['acceptee_a']),
      refuseeA: JsonHelper.parseDateTimeNullable(json['refusee_a']),
      realiseeA: JsonHelper.parseDateTimeNullable(json['realisee_a']),
      medecin: medecin,
      patient: patient,
      createdAt:
          JsonHelper.parseDateTimeNullable(json['created_at']) ??
          DateTime.now(),
      updatedAt:
          JsonHelper.parseDateTimeNullable(json['updated_at']) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'patient_id': patientId,
    'medecin_id': medecinId,
    'titre': titre,
    'description': description,
    'type': type,
    'priorite': priorite,
    'statut': statut,
    if (dateEcheance != null) 'date_echeance': dateEcheance!.toIso8601String(),
    if (notes != null) 'notes': notes,
    if (motifRefus != null) 'motif_refus': motifRefus,
  };

  @override
  List<Object?> get props => [
    id,
    patientId,
    medecinId,
    titre,
    description,
    type,
    priorite,
    statut,
    dateEcheance,
    estExpiree,
    createdAt,
    updatedAt,
  ];
}
