class RapportMensuelModel {
  final Map<String, dynamic> statistiques;
  final List<dynamic> alertes;
  final String? periode;

  RapportMensuelModel({
    required this.statistiques,
    required this.alertes,
    this.periode,
  });

  factory RapportMensuelModel.fromJson(Map<String, dynamic> json) {
    return RapportMensuelModel(
      statistiques: json['statistiques'] as Map<String, dynamic>? ?? {},
      alertes: json['alertes'] as List<dynamic>? ?? [],
      periode: json['periode']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'statistiques': statistiques,
      'alertes': alertes,
      'periode': periode,
    };
  }
}

class RapportGlobalModel {
  final Map<String, dynamic> donnees;

  RapportGlobalModel({required this.donnees});

  factory RapportGlobalModel.fromJson(Map<String, dynamic> json) {
    return RapportGlobalModel(
      donnees: json['donnees'] as Map<String, dynamic>? ?? json,
    );
  }

  Map<String, dynamic> toJson() {
    return {'donnees': donnees};
  }
}
