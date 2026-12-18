class NotificationFamilleModel {
  final String id;
  final String familleId;
  final String patientId;
  final String type;
  final String titre;
  final String message;
  final bool lue;
  final DateTime createdAt;

  NotificationFamilleModel({
    required this.id,
    required this.familleId,
    required this.patientId,
    required this.type,
    required this.titre,
    required this.message,
    required this.lue,
    required this.createdAt,
  });

  factory NotificationFamilleModel.fromJson(Map<String, dynamic> json) {
    return NotificationFamilleModel(
      id: json['id'],
      familleId: json['famille_id'],
      patientId: json['patient_id'],
      type: json['type'],
      titre: json['titre'],
      message: json['message'],
      lue: json['lue'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'famille_id': familleId,
      'patient_id': patientId,
      'type': type,
      'titre': titre,
      'message': message,
      'lue': lue,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
