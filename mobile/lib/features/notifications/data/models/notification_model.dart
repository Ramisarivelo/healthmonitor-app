// mobile_flutter/lib/features/notifications/data/models/notification_model.dart
//
// =============================================================================
// CORRECTIONS APPLIQUÉES :
//
// BUG-NOTIF-01 — HistoriqueNotification utilisait des champs fictifs
//   (utilisateur_id, corps, succes, lu) alors que la vraie table
//   historiques_notifications (dump SQL) a :
//   destinataire_id, contenu, statut ('en_attente'|'envoye'|'echec'|'lu')
//   FIX : Aligner les champs sur le schéma réel de la BDD.
//
// BUG-NOTIF-02 — ConfigurationNotification.fromJson ne gérait pas
//   le champ 'delai_rappel_minutes' de la vraie table.
//   FIX : Ajouter delai_rappel_minutes et ses alias.
//
// F-04 [MINEUR] — unnecessary_cast lignes 392 et 394
//   FIX : Supprimer les casts redondants 'as int' dans MapEntry
// =============================================================================

// ═══════════════════════════════════════════════════════════════════════════
//  HISTORIQUE NOTIFICATION
// ═══════════════════════════════════════════════════════════════════════════

class HistoriqueNotification {
  final String id;
  final String destinataireId;
  final String? alerteId;
  final String canal;
  final String titre;
  final String contenu;
  final String statut;
  final DateTime? envoyeA;
  final DateTime? luA;
  final DateTime createdAt;
  final String? erreur;

  HistoriqueNotification({
    required this.id,
    required this.destinataireId,
    this.alerteId,
    required this.canal,
    required this.titre,
    required this.contenu,
    required this.statut,
    this.envoyeA,
    this.luA,
    required this.createdAt,
    this.erreur,
  });

  // ── Getters de compatibilité ──
  @Deprecated('Utiliser destinataireId à la place')
  String get utilisateurId => destinataireId;

  @Deprecated('Utiliser contenu à la place')
  String get corps => contenu;

  @Deprecated('Utiliser statut pour déterminer si lu')
  bool get lu => statut == 'lu';

  @Deprecated('Utiliser statut pour déterminer si succès')
  bool get succes => statut != 'echec';

  // ── Nouveaux getters ──
  bool get estLu => statut == 'lu' || luA != null;
  bool get estEchec => statut == 'echec';
  bool get estEnvoye => statut == 'envoye' || statut == 'lu';
  bool get estEnAttente => statut == 'en_attente';

  String get statutLabel {
    switch (statut) {
      case 'en_attente':
        return 'En attente';
      case 'envoye':
        return 'Envoyé';
      case 'echec':
        return 'Échec';
      case 'lu':
        return 'Lu';
      default:
        return statut;
    }
  }

  String get statutIcon {
    switch (statut) {
      case 'en_attente':
        return '⏳';
      case 'envoye':
        return '📤';
      case 'echec':
        return '❌';
      case 'lu':
        return '✅';
      default:
        return '📨';
    }
  }

  factory HistoriqueNotification.fromJson(Map<String, dynamic> json) {
    return HistoriqueNotification(
      id: json['id']?.toString() ?? '',
      destinataireId:
          json['destinataire_id']?.toString() ??
          json['utilisateur_id']?.toString() ??
          '',
      alerteId: json['alerte_id']?.toString(),
      canal: json['canal']?.toString() ?? 'in_app',
      titre: json['titre']?.toString() ?? '',
      contenu: json['contenu']?.toString() ?? json['corps']?.toString() ?? '',
      statut: json['statut']?.toString() ?? 'envoye',
      envoyeA: json['envoye_a'] != null
          ? DateTime.tryParse(json['envoye_a'].toString())
          : null,
      luA: json['lu_a'] != null
          ? DateTime.tryParse(json['lu_a'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      erreur: json['erreur']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'destinataire_id': destinataireId,
    'alerte_id': alerteId,
    'canal': canal,
    'titre': titre,
    'contenu': contenu,
    'statut': statut,
    'envoye_a': envoyeA?.toIso8601String(),
    'lu_a': luA?.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'erreur': erreur,
  };

  HistoriqueNotification copyWith({
    String? id,
    String? destinataireId,
    String? alerteId,
    String? canal,
    String? titre,
    String? contenu,
    String? statut,
    DateTime? envoyeA,
    DateTime? luA,
    DateTime? createdAt,
    String? erreur,
  }) {
    return HistoriqueNotification(
      id: id ?? this.id,
      destinataireId: destinataireId ?? this.destinataireId,
      alerteId: alerteId ?? this.alerteId,
      canal: canal ?? this.canal,
      titre: titre ?? this.titre,
      contenu: contenu ?? this.contenu,
      statut: statut ?? this.statut,
      envoyeA: envoyeA ?? this.envoyeA,
      luA: luA ?? this.luA,
      createdAt: createdAt ?? this.createdAt,
      erreur: erreur ?? this.erreur,
    );
  }

  @override
  String toString() {
    return 'HistoriqueNotification(id: $id, destinataireId: $destinataireId, canal: $canal, statut: $statut)';
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  CONFIGURATION NOTIFICATION
// ═══════════════════════════════════════════════════════════════════════════

class ConfigurationNotification {
  final String? id;
  final bool pushActive;
  final bool smsActive;
  final bool emailActive;
  final int delaiReescaladeMin;
  final int seuilWarning;
  final int seuilUrgent;
  final int seuilCritique;
  final bool actif;
  final bool smtpConfigure;
  final bool smsConfigure;
  final bool fcmConfigure;

  ConfigurationNotification({
    this.id,
    required this.pushActive,
    required this.smsActive,
    required this.emailActive,
    required this.delaiReescaladeMin,
    this.seuilWarning = 1,
    this.seuilUrgent = 2,
    this.seuilCritique = 3,
    this.actif = true,
    this.smtpConfigure = false,
    this.smsConfigure = false,
    this.fcmConfigure = false,
  });

  int get delaiRappelMinutes => delaiReescaladeMin;

  bool get hasAnyChannelActive => pushActive || smsActive || emailActive;

  bool get canSendPush => pushActive && fcmConfigure;
  bool get canSendSms => smsActive && smsConfigure;
  bool get canSendEmail => emailActive && smtpConfigure;

  List<String> get activeChannels {
    final channels = <String>[];
    if (pushActive) channels.add('push');
    if (smsActive) channels.add('sms');
    if (emailActive) channels.add('email');
    return channels;
  }

  factory ConfigurationNotification.fromJson(Map<String, dynamic> json) {
    return ConfigurationNotification(
      id: json['id']?.toString(),
      pushActive: _parseBool(json['push_active']),
      smsActive: _parseBool(json['sms_active']),
      emailActive: _parseBool(json['email_active']),
      delaiReescaladeMin:
          (json['delai_rappel_minutes'] as num?)?.toInt() ??
          (json['delai_reescalade_min'] as num?)?.toInt() ??
          15,
      seuilWarning: (json['seuil_warning'] as num?)?.toInt() ?? 1,
      seuilUrgent: (json['seuil_urgent'] as num?)?.toInt() ?? 2,
      seuilCritique: (json['seuil_critique'] as num?)?.toInt() ?? 3,
      actif: _parseBool(json['actif'], defaultValue: true),
      smtpConfigure: _parseBool(json['smtp_configure']),
      smsConfigure: _parseBool(json['sms_configure']),
      fcmConfigure: _parseBool(json['fcm_configure']),
    );
  }

  Map<String, dynamic> toJson() => {
    'push_active': pushActive,
    'sms_active': smsActive,
    'email_active': emailActive,
    'delai_rappel_minutes': delaiReescaladeMin,
    'seuil_warning': seuilWarning,
    'seuil_urgent': seuilUrgent,
    'seuil_critique': seuilCritique,
    'actif': actif,
    'smtp_configure': smtpConfigure,
    'sms_configure': smsConfigure,
    'fcm_configure': fcmConfigure,
  };

  static bool _parseBool(dynamic v, {bool defaultValue = false}) {
    if (v == null) return defaultValue;
    if (v is bool) return v;
    if (v is int) return v == 1;
    if (v is String) return v == '1' || v.toLowerCase() == 'true';
    return defaultValue;
  }

  ConfigurationNotification copyWith({
    String? id,
    bool? pushActive,
    bool? smsActive,
    bool? emailActive,
    int? delaiReescaladeMin,
    int? seuilWarning,
    int? seuilUrgent,
    int? seuilCritique,
    bool? actif,
    bool? smtpConfigure,
    bool? smsConfigure,
    bool? fcmConfigure,
  }) {
    return ConfigurationNotification(
      id: id ?? this.id,
      pushActive: pushActive ?? this.pushActive,
      smsActive: smsActive ?? this.smsActive,
      emailActive: emailActive ?? this.emailActive,
      delaiReescaladeMin: delaiReescaladeMin ?? this.delaiReescaladeMin,
      seuilWarning: seuilWarning ?? this.seuilWarning,
      seuilUrgent: seuilUrgent ?? this.seuilUrgent,
      seuilCritique: seuilCritique ?? this.seuilCritique,
      actif: actif ?? this.actif,
      smtpConfigure: smtpConfigure ?? this.smtpConfigure,
      smsConfigure: smsConfigure ?? this.smsConfigure,
      fcmConfigure: fcmConfigure ?? this.fcmConfigure,
    );
  }

  @override
  String toString() {
    return 'ConfigurationNotification(id: $id, pushActive: $pushActive, smsActive: $smsActive, emailActive: $emailActive, delaiReescaladeMin: $delaiReescaladeMin)';
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  MODÈLE DE REQUÊTE DE CONFIGURATION
// ═══════════════════════════════════════════════════════════════════════════

class ConfigurationNotificationRequest {
  final bool pushActive;
  final bool smsActive;
  final bool emailActive;
  final int delaiReescaladeMin;
  final int seuilWarning;
  final int seuilUrgent;
  final int seuilCritique;
  final bool actif;

  const ConfigurationNotificationRequest({
    required this.pushActive,
    required this.smsActive,
    required this.emailActive,
    required this.delaiReescaladeMin,
    this.seuilWarning = 1,
    this.seuilUrgent = 2,
    this.seuilCritique = 3,
    this.actif = true,
  });

  Map<String, dynamic> toJson() => {
    'push_active': pushActive,
    'sms_active': smsActive,
    'email_active': emailActive,
    'delai_rappel_minutes': delaiReescaladeMin,
    'seuil_warning': seuilWarning,
    'seuil_urgent': seuilUrgent,
    'seuil_critique': seuilCritique,
    'actif': actif,
  };
}

// ═══════════════════════════════════════════════════════════════════════════
//  STATISTIQUES NOTIFICATIONS
// ═══════════════════════════════════════════════════════════════════════════

class StatistiquesNotifications {
  final int totalEnvoyees;
  final int totalLues;
  final int totalEchecs;
  final int totalEnAttente;
  final Map<String, int> parCanal;
  final Map<String, int> parStatut;

  const StatistiquesNotifications({
    this.totalEnvoyees = 0,
    this.totalLues = 0,
    this.totalEchecs = 0,
    this.totalEnAttente = 0,
    this.parCanal = const {},
    this.parStatut = const {},
  });

  int get total => totalEnvoyees + totalLues + totalEchecs + totalEnAttente;

  double get tauxSucces {
    final totalNotifications = totalEnvoyees + totalLues + totalEchecs;
    if (totalNotifications == 0) return 0.0;
    return ((totalEnvoyees + totalLues) / totalNotifications * 100);
  }

  double get tauxLecture {
    final totalEnvoyeesTotal = totalEnvoyees + totalLues;
    if (totalEnvoyeesTotal == 0) return 0.0;
    return (totalLues / totalEnvoyeesTotal * 100);
  }

  factory StatistiquesNotifications.fromJson(Map<String, dynamic> json) {
    return StatistiquesNotifications(
      totalEnvoyees: (json['total_envoyees'] as num?)?.toInt() ?? 0,
      totalLues: (json['total_lues'] as num?)?.toInt() ?? 0,
      totalEchecs: (json['total_echecs'] as num?)?.toInt() ?? 0,
      totalEnAttente: (json['total_en_attente'] as num?)?.toInt() ?? 0,
      // ✅ FIX : Suppression des casts redondants 'as int'
      parCanal: Map<String, int>.from(
        json['par_canal'] as Map? ?? {},
      ).map((k, v) => MapEntry(k, v)),
      parStatut: Map<String, int>.from(
        json['par_statut'] as Map? ?? {},
      ).map((k, v) => MapEntry(k, v)),
    );
  }
}
