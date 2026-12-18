class ParametreSecuriteModel {
  final String id;
  final int mdpLongueurMin;
  final bool mdpComplexiteRequise;
  final int mdpExpirationJours;
  final int sessionDureeMinutes;
  final int sessionMaxSimultanees;
  final bool doubleAuthObligatoire;
  final int verrouillageTentatives;
  final int verrouillageDureeMin;
  final List<String>? ipsAutoriseesAdmin;
  final List<String>? ipsBloquees;
  final int rateLimitRequetes;
  final int rateLimitAuthTentatives;

  ParametreSecuriteModel({
    required this.id,
    required this.mdpLongueurMin,
    required this.mdpComplexiteRequise,
    required this.mdpExpirationJours,
    required this.sessionDureeMinutes,
    required this.sessionMaxSimultanees,
    required this.doubleAuthObligatoire,
    required this.verrouillageTentatives,
    required this.verrouillageDureeMin,
    this.ipsAutoriseesAdmin,
    this.ipsBloquees,
    required this.rateLimitRequetes,
    required this.rateLimitAuthTentatives,
  });

  factory ParametreSecuriteModel.fromJson(Map<String, dynamic> json) {
    return ParametreSecuriteModel(
      id: json['id']?.toString() ?? '',
      mdpLongueurMin: json['mdp_longueur_min'] is int
          ? json['mdp_longueur_min']
          : int.tryParse(json['mdp_longueur_min']?.toString() ?? '8') ?? 8,
      mdpComplexiteRequise:
          json['mdp_complexite_requise'] == true ||
          json['mdp_complexite_requise'] == 1 ||
          json['mdp_complexite_requise'] == '1',
      mdpExpirationJours: json['mdp_expiration_jours'] is int
          ? json['mdp_expiration_jours']
          : int.tryParse(json['mdp_expiration_jours']?.toString() ?? '90') ??
                90,
      sessionDureeMinutes: json['session_duree_minutes'] is int
          ? json['session_duree_minutes']
          : int.tryParse(json['session_duree_minutes']?.toString() ?? '30') ??
                30,
      sessionMaxSimultanees: json['session_max_simultanees'] is int
          ? json['session_max_simultanees']
          : int.tryParse(json['session_max_simultanees']?.toString() ?? '1') ??
                1,
      doubleAuthObligatoire:
          json['double_auth_obligatoire'] == true ||
          json['double_auth_obligatoire'] == 1 ||
          json['double_auth_obligatoire'] == '1',
      verrouillageTentatives: json['verrouillage_tentatives'] is int
          ? json['verrouillage_tentatives']
          : int.tryParse(json['verrouillage_tentatives']?.toString() ?? '5') ??
                5,
      verrouillageDureeMin: json['verrouillage_duree_min'] is int
          ? json['verrouillage_duree_min']
          : int.tryParse(json['verrouillage_duree_min']?.toString() ?? '15') ??
                15,
      ipsAutoriseesAdmin: json['ips_autorisees_admin'] is List
          ? List<String>.from(json['ips_autorisees_admin'])
          : null,
      ipsBloquees: json['ips_bloquees'] is List
          ? List<String>.from(json['ips_bloquees'])
          : null,
      rateLimitRequetes: json['rate_limit_requetes'] is int
          ? json['rate_limit_requetes']
          : int.tryParse(json['rate_limit_requetes']?.toString() ?? '60') ?? 60,
      rateLimitAuthTentatives: json['rate_limit_auth_tentatives'] is int
          ? json['rate_limit_auth_tentatives']
          : int.tryParse(
                  json['rate_limit_auth_tentatives']?.toString() ?? '5',
                ) ??
                5,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'mdp_longueur_min': mdpLongueurMin,
      'mdp_complexite_requise': mdpComplexiteRequise,
      'mdp_expiration_jours': mdpExpirationJours,
      'session_duree_minutes': sessionDureeMinutes,
      'session_max_simultanees': sessionMaxSimultanees,
      'double_auth_obligatoire': doubleAuthObligatoire,
      'verrouillage_tentatives': verrouillageTentatives,
      'verrouillage_duree_min': verrouillageDureeMin,
      'ips_autorisees_admin': ipsAutoriseesAdmin,
      'ips_bloquees': ipsBloquees,
      'rate_limit_requetes': rateLimitRequetes,
      'rate_limit_auth_tentatives': rateLimitAuthTentatives,
    };
  }

  ParametreSecuriteModel copyWith({
    String? id,
    int? mdpLongueurMin,
    bool? mdpComplexiteRequise,
    int? mdpExpirationJours,
    int? sessionDureeMinutes,
    int? sessionMaxSimultanees,
    bool? doubleAuthObligatoire,
    int? verrouillageTentatives,
    int? verrouillageDureeMin,
    List<String>? ipsAutoriseesAdmin,
    List<String>? ipsBloquees,
    int? rateLimitRequetes,
    int? rateLimitAuthTentatives,
  }) {
    return ParametreSecuriteModel(
      id: id ?? this.id,
      mdpLongueurMin: mdpLongueurMin ?? this.mdpLongueurMin,
      mdpComplexiteRequise: mdpComplexiteRequise ?? this.mdpComplexiteRequise,
      mdpExpirationJours: mdpExpirationJours ?? this.mdpExpirationJours,
      sessionDureeMinutes: sessionDureeMinutes ?? this.sessionDureeMinutes,
      sessionMaxSimultanees:
          sessionMaxSimultanees ?? this.sessionMaxSimultanees,
      doubleAuthObligatoire:
          doubleAuthObligatoire ?? this.doubleAuthObligatoire,
      verrouillageTentatives:
          verrouillageTentatives ?? this.verrouillageTentatives,
      verrouillageDureeMin: verrouillageDureeMin ?? this.verrouillageDureeMin,
      ipsAutoriseesAdmin: ipsAutoriseesAdmin ?? this.ipsAutoriseesAdmin,
      ipsBloquees: ipsBloquees ?? this.ipsBloquees,
      rateLimitRequetes: rateLimitRequetes ?? this.rateLimitRequetes,
      rateLimitAuthTentatives:
          rateLimitAuthTentatives ?? this.rateLimitAuthTentatives,
    );
  }
}
