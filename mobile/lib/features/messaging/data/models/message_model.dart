// lib/features/messaging/data/models/message_model.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIONS APPLIQUÉES
// ════════════════════════════════════════════════════════════════════════════
//
// FIX-MSG-03 — DateTime.parse() → DateTime.tryParse() pour éviter les crashs
//              sur dates malformées.
// FIX-MSG-04 — ConversationModel.fromJson() supporte désormais deux formats :
//   Format 1 (plat) : { patient_id, patient_nom, patient_prenom, ... }
//   Format 2 (imbriqué) : { patient: { id, nom, prenom }, medecin: {...} }
// FIX-MSG-05 — Champs optionnels tous nullable avec valeurs par défaut.
// ════════════════════════════════════════════════════════════════════════════

import 'package:equatable/equatable.dart';
import '../../../../core/utils/json_helper.dart';

// ─────────────────────────────────────────────────────────────────────────────
// MESSAGE MODEL
// ─────────────────────────────────────────────────────────────────────────────

class MessageModel extends Equatable {
  final String id;
  final String conversationId;
  final String expediteurId;
  final String destinataireId;
  final String contenu;
  final DateTime createdAt;
  final bool estLu;
  final DateTime? luA;

  // Informations optionnelles sur l'expéditeur (selon la réponse backend)
  final String? expediteurNom;
  final String? expediteurPrenom;

  const MessageModel({
    required this.id,
    required this.conversationId,
    required this.expediteurId,
    required this.destinataireId,
    required this.contenu,
    required this.createdAt,
    this.estLu = false,
    this.luA,
    this.expediteurNom,
    this.expediteurPrenom,
  });

  String get expediteurNomComplet {
    if (expediteurNom != null || expediteurPrenom != null) {
      return '${expediteurPrenom ?? ''} ${expediteurNom ?? ''}'.trim();
    }
    return '';
  }

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    // ── Expéditeur — peut être dans un objet imbriqué ──────────────────────
    String expediteurId = json['expediteur_id']?.toString() ?? '';
    String? expediteurNom;
    String? expediteurPrenom;

    final expediteurObj = json['expediteur'];
    if (expediteurObj is Map) {
      expediteurId = expediteurObj['id']?.toString() ?? expediteurId;
      expediteurNom = expediteurObj['nom']?.toString();
      expediteurPrenom = expediteurObj['prenom']?.toString();
    }

    // ── Destinataire ───────────────────────────────────────────────────────
    String destinataireId = json['destinataire_id']?.toString() ?? '';
    final destinataireObj = json['destinataire'];
    if (destinataireObj is Map) {
      destinataireId = destinataireObj['id']?.toString() ?? destinataireId;
    }

    return MessageModel(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversation_id']?.toString() ?? '',
      expediteurId: expediteurId,
      destinataireId: destinataireId,
      contenu: json['contenu']?.toString() ?? '',
      // FIX-MSG-03 : tryParse au lieu de parse
      createdAt: JsonHelper.parseDateTime(json['created_at']),
      estLu: JsonHelper.parseBool(json['est_lu']),
      luA: JsonHelper.parseDateTimeNullable(json['lu_a']),
      expediteurNom: expediteurNom,
      expediteurPrenom: expediteurPrenom,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'conversation_id': conversationId,
    'expediteur_id': expediteurId,
    'destinataire_id': destinataireId,
    'contenu': contenu,
    'created_at': createdAt.toIso8601String(),
    'est_lu': estLu,
    if (luA != null) 'lu_a': luA!.toIso8601String(),
  };

  MessageModel copyWith({
    String? id,
    String? conversationId,
    String? expediteurId,
    String? destinataireId,
    String? contenu,
    DateTime? createdAt,
    bool? estLu,
    DateTime? luA,
    String? expediteurNom,
    String? expediteurPrenom,
  }) {
    return MessageModel(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      expediteurId: expediteurId ?? this.expediteurId,
      destinataireId: destinataireId ?? this.destinataireId,
      contenu: contenu ?? this.contenu,
      createdAt: createdAt ?? this.createdAt,
      estLu: estLu ?? this.estLu,
      luA: luA ?? this.luA,
      expediteurNom: expediteurNom ?? this.expediteurNom,
      expediteurPrenom: expediteurPrenom ?? this.expediteurPrenom,
    );
  }

  @override
  List<Object?> get props => [
    id,
    conversationId,
    expediteurId,
    contenu,
    createdAt,
    estLu,
  ];
}

// ─────────────────────────────────────────────────────────────────────────────
// CONVERSATION MODEL
// ─────────────────────────────────────────────────────────────────────────────

class ConversationModel extends Equatable {
  final String id;
  final String patientId;
  final String patientNom;
  final String patientPrenom;
  final String? medecinId;
  final String? medecinNom;
  final String? medecinPrenom;
  final String dernierMessage;
  final DateTime dernierMessageAt;
  final int nbNonLus;

  // Participants pour affichage — dérivé des champs ci-dessus
  final String? autreParticipantId;
  final String? autreParticipantNom;

  const ConversationModel({
    required this.id,
    required this.patientId,
    required this.patientNom,
    required this.patientPrenom,
    this.medecinId,
    this.medecinNom,
    this.medecinPrenom,
    required this.dernierMessage,
    required this.dernierMessageAt,
    this.nbNonLus = 0,
    this.autreParticipantId,
    this.autreParticipantNom,
  });

  String get patientNomComplet => '$patientPrenom $patientNom'.trim();
  String get medecinNomComplet => (medecinPrenom != null || medecinNom != null)
      ? '${medecinPrenom ?? ''} ${medecinNom ?? ''}'.trim()
      : 'Médecin';

  // FIX-MSG-04 : Support des deux formats de réponse Laravel
  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    // ── Format 2 : objet patient imbriqué ─────────────────────────────────
    String patientId = '';
    String patientNom = '';
    String patientPrenom = '';

    final patientObj = json['patient'];
    if (patientObj is Map) {
      patientId = patientObj['id']?.toString() ?? '';
      patientNom = patientObj['nom']?.toString() ?? '';
      patientPrenom = patientObj['prenom']?.toString() ?? '';
    } else {
      // Format 1 : champs plats
      patientId = json['patient_id']?.toString() ?? '';
      patientNom = json['patient_nom']?.toString() ?? '';
      patientPrenom = json['patient_prenom']?.toString() ?? '';
    }

    // ── Médecin ────────────────────────────────────────────────────────────
    String? medecinId;
    String? medecinNom;
    String? medecinPrenom;

    final medecinObj = json['medecin'];
    if (medecinObj is Map) {
      medecinId = medecinObj['id']?.toString();
      medecinNom = medecinObj['nom']?.toString();
      medecinPrenom = medecinObj['prenom']?.toString();
    } else {
      medecinId = json['medecin_id']?.toString();
      medecinNom = json['medecin_nom']?.toString();
      medecinPrenom = json['medecin_prenom']?.toString();
    }

    // ── Dernier message ────────────────────────────────────────────────────
    String dernierMessage = '';
    final dernierMsgRaw = json['dernier_message'];
    if (dernierMsgRaw is String) {
      dernierMessage = dernierMsgRaw;
    } else if (dernierMsgRaw is Map) {
      dernierMessage = dernierMsgRaw['contenu']?.toString() ?? '';
    }

    // ── Autres participants (format alternatif) ────────────────────────────
    String? autreParticipantId;
    String? autreParticipantNom;
    final participants = json['participants'];
    if (participants is List && participants.isNotEmpty) {
      // Prendre le premier participant différent du patient
      for (final p in participants) {
        if (p is Map && p['id']?.toString() != patientId) {
          autreParticipantId = p['id']?.toString();
          autreParticipantNom = '${p['prenom'] ?? ''} ${p['nom'] ?? ''}'.trim();
          break;
        }
      }
    }

    return ConversationModel(
      id: json['id']?.toString() ?? '',
      patientId: patientId,
      patientNom: patientNom,
      patientPrenom: patientPrenom,
      medecinId: medecinId,
      medecinNom: medecinNom,
      medecinPrenom: medecinPrenom,
      dernierMessage: dernierMessage,
      // FIX-MSG-03 : tryParse
      dernierMessageAt:
          JsonHelper.parseDateTimeNullable(
            json['dernier_message_at'] ??
                json['updated_at'] ??
                json['created_at'],
          ) ??
          DateTime.now(),
      nbNonLus: JsonHelper.parseInt(json['nb_non_lus'] ?? json['unread_count']),
      autreParticipantId: autreParticipantId,
      autreParticipantNom: autreParticipantNom,
    );
  }

  @override
  List<Object?> get props => [
    id,
    patientId,
    medecinId,
    dernierMessageAt,
    nbNonLus,
  ];
}

// ─────────────────────────────────────────────────────────────────────────────
// API EXCEPTION (locale pour ce module, ré-exporte celle de api_service)
// ─────────────────────────────────────────────────────────────────────────────

// Note : ApiException est définie dans api_service.dart et réexportée ici
// pour la compatibilité avec le messaging_repository existant.
// Import explicite dans messaging_repository.dart :
//   import '../../../../core/utils/api_service.dart';
