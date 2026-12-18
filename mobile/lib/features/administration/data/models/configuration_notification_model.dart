/// Modèle de configuration des notifications pour l'administration.
///
/// Aligné sur le backend qui attend/retourne les champs suivants :
///   - `email_active` (bool)
///   - `sms_active` (bool)
///   - `push_active` (bool)
///   - `seuil_warning` (int)
///   - `seuil_urgent` (int)
///   - `seuil_critique` (int)
///   - `delai_rappel_minutes` (int)
///
/// La réponse du backend est encapsulée dans : { "succes": true, "donnees": { "configuration": { ... } } }
class ConfigurationNotificationModel {
  final String id;
  final bool emailActive;
  final bool smsActive;
  final bool pushActive;
  final int seuilWarning;
  final int seuilUrgent;
  final int seuilCritique;
  final int delaiRappelMinutes;

  ConfigurationNotificationModel({
    required this.id,
    required this.emailActive,
    required this.smsActive,
    required this.pushActive,
    required this.seuilWarning,
    required this.seuilUrgent,
    required this.seuilCritique,
    required this.delaiRappelMinutes,
  });

  /// Crée une instance depuis un JSON brut (extrait de la clé `configuration`).
  factory ConfigurationNotificationModel.fromJson(Map<String, dynamic> json) {
    return ConfigurationNotificationModel(
      id: json['id']?.toString() ?? '',
      emailActive: json['email_active'] ?? false,
      smsActive: json['sms_active'] ?? false,
      pushActive: json['push_active'] ?? false,
      seuilWarning: json['seuil_warning'] is int
          ? json['seuil_warning']
          : int.tryParse(json['seuil_warning']?.toString() ?? '0') ?? 0,
      seuilUrgent: json['seuil_urgent'] is int
          ? json['seuil_urgent']
          : int.tryParse(json['seuil_urgent']?.toString() ?? '0') ?? 0,
      seuilCritique: json['seuil_critique'] is int
          ? json['seuil_critique']
          : int.tryParse(json['seuil_critique']?.toString() ?? '0') ?? 0,
      delaiRappelMinutes: json['delai_rappel_minutes'] is int
          ? json['delai_rappel_minutes']
          : int.tryParse(json['delai_rappel_minutes']?.toString() ?? '0') ?? 0,
    );
  }

  /// Convertit l'objet en Map pour l'envoi (PUT).
  Map<String, dynamic> toJson() {
    return {
      'email_active': emailActive,
      'sms_active': smsActive,
      'push_active': pushActive,
      'seuil_warning': seuilWarning,
      'seuil_urgent': seuilUrgent,
      'seuil_critique': seuilCritique,
      'delai_rappel_minutes': delaiRappelMinutes,
    };
  }

  /// Crée une copie avec des champs modifiés.
  ConfigurationNotificationModel copyWith({
    String? id,
    bool? emailActive,
    bool? smsActive,
    bool? pushActive,
    int? seuilWarning,
    int? seuilUrgent,
    int? seuilCritique,
    int? delaiRappelMinutes,
  }) {
    return ConfigurationNotificationModel(
      id: id ?? this.id,
      emailActive: emailActive ?? this.emailActive,
      smsActive: smsActive ?? this.smsActive,
      pushActive: pushActive ?? this.pushActive,
      seuilWarning: seuilWarning ?? this.seuilWarning,
      seuilUrgent: seuilUrgent ?? this.seuilUrgent,
      seuilCritique: seuilCritique ?? this.seuilCritique,
      delaiRappelMinutes: delaiRappelMinutes ?? this.delaiRappelMinutes,
    );
  }

  @override
  String toString() {
    return 'ConfigurationNotificationModel{id: $id, emailActive: $emailActive, smsActive: $smsActive, pushActive: $pushActive, seuilWarning: $seuilWarning, seuilUrgent: $seuilUrgent, seuilCritique: $seuilCritique, delaiRappelMinutes: $delaiRappelMinutes}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConfigurationNotificationModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          emailActive == other.emailActive &&
          smsActive == other.smsActive &&
          pushActive == other.pushActive &&
          seuilWarning == other.seuilWarning &&
          seuilUrgent == other.seuilUrgent &&
          seuilCritique == other.seuilCritique &&
          delaiRappelMinutes == other.delaiRappelMinutes;

  @override
  int get hashCode =>
      id.hashCode ^
      emailActive.hashCode ^
      smsActive.hashCode ^
      pushActive.hashCode ^
      seuilWarning.hashCode ^
      seuilUrgent.hashCode ^
      seuilCritique.hashCode ^
      delaiRappelMinutes.hashCode;
}
