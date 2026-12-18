class LienFamilleModel {
  final String id;
  final String patientId;
  final String familleId;
  final String lienParente;
  final String statut;
  final bool recoitAlertes;
  final bool recoitUrgences;
  final bool peutVoirDashboard;
  final bool recoitMessagesMedecin;

  LienFamilleModel({
    required this.id,
    required this.patientId,
    required this.familleId,
    required this.lienParente,
    required this.statut,
    required this.recoitAlertes,
    required this.recoitUrgences,
    required this.peutVoirDashboard,
    required this.recoitMessagesMedecin,
  });

  factory LienFamilleModel.fromJson(Map<String, dynamic> json) {
    return LienFamilleModel(
      id: json['id'],
      patientId: json['patient_id'],
      familleId: json['famille_id'],
      lienParente: json['lien_parente'],
      statut: json['statut'],
      recoitAlertes: json['recoit_alertes'] ?? false,
      recoitUrgences: json['recoit_urgences'] ?? false,
      peutVoirDashboard: json['peut_voir_dashboard'] ?? false,
      recoitMessagesMedecin: json['recoit_messages_medecin'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      'famille_id': familleId,
      'lien_parente': lienParente,
      'statut': statut,
      'recoit_alertes': recoitAlertes,
      'recoit_urgences': recoitUrgences,
      'peut_voir_dashboard': peutVoirDashboard,
      'recoit_messages_medecin': recoitMessagesMedecin,
    };
  }
}
