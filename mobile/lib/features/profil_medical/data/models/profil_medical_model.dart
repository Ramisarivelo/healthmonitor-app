// mobile_flutter/lib/features/profil_medical/data/models/profil_medical_model.dart
// ✅ Utilisation de JsonHelper

import 'package:equatable/equatable.dart';
import '../../../../core/utils/json_helper.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  ALLERGIE — table `allergies`
// ═══════════════════════════════════════════════════════════════════════════

class AllergieModel extends Equatable {
  final String? id;
  final String? profilMedicalId;
  final String substance;

  /// 'alimentaire' | 'medicamenteuse' | 'environnementale' | 'contact' | 'autre'
  final String typeAllergie;

  /// 'legere' | 'moderee' | 'severe' | 'anaphylactique'
  final String gravite;

  final String? symptomes;
  final String? traitementUrgence;
  final bool porteeBraceletAlerte;
  final DateTime? dateDecouverte;
  final bool confirmeeTest;
  final String? notes;

  const AllergieModel({
    this.id,
    this.profilMedicalId,
    required this.substance,
    this.typeAllergie = 'autre',
    this.gravite = 'legere',
    this.symptomes,
    this.traitementUrgence,
    this.porteeBraceletAlerte = false,
    this.dateDecouverte,
    this.confirmeeTest = false,
    this.notes,
  });

  static const List<String> types = [
    'alimentaire',
    'medicamenteuse',
    'environnementale',
    'contact',
    'autre',
  ];

  static const List<String> gravites = [
    'legere',
    'moderee',
    'severe',
    'anaphylactique',
  ];

  String get typeLabel {
    switch (typeAllergie) {
      case 'alimentaire':
        return 'Alimentaire';
      case 'medicamenteuse':
        return 'Médicamenteuse';
      case 'environnementale':
        return 'Environnementale';
      case 'contact':
        return 'Contact';
      default:
        return 'Autre';
    }
  }

  String get graviteLabel {
    switch (gravite) {
      case 'legere':
        return 'Légère';
      case 'moderee':
        return 'Modérée';
      case 'severe':
        return 'Sévère';
      case 'anaphylactique':
        return 'Anaphylactique';
      default:
        return gravite;
    }
  }

  factory AllergieModel.fromJson(Map<String, dynamic> json) {
    return AllergieModel(
      id: JsonHelper.parseStringNullable(json['id']),
      profilMedicalId: JsonHelper.parseStringNullable(
        json['profil_medical_id'],
      ),
      substance: JsonHelper.parseString(json['substance']),
      typeAllergie: JsonHelper.parseString(json['type_allergie'], 'autre'),
      gravite: JsonHelper.parseString(json['gravite'], 'legere'),
      symptomes: JsonHelper.parseStringNullable(json['symptomes']),
      traitementUrgence: JsonHelper.parseStringNullable(
        json['traitement_urgence'],
      ),
      porteeBraceletAlerte: JsonHelper.parseBool(json['porte_bracelet_alerte']),
      dateDecouverte: JsonHelper.parseDateTimeNullable(json['date_decouverte']),
      confirmeeTest: JsonHelper.parseBool(json['confirmee_test']),
      notes: JsonHelper.parseStringNullable(json['notes']),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    if (profilMedicalId != null) 'profil_medical_id': profilMedicalId,
    'substance': substance,
    'type_allergie': typeAllergie,
    'gravite': gravite,
    if (symptomes != null && symptomes!.isNotEmpty) 'symptomes': symptomes,
    if (traitementUrgence != null && traitementUrgence!.isNotEmpty)
      'traitement_urgence': traitementUrgence,
    'porte_bracelet_alerte': porteeBraceletAlerte,
    if (dateDecouverte != null)
      'date_decouverte': dateDecouverte!.toIso8601String().split('T')[0],
    'confirmee_test': confirmeeTest,
    if (notes != null && notes!.isNotEmpty) 'notes': notes,
  };

  AllergieModel copyWith({
    String? id,
    String? profilMedicalId,
    String? substance,
    String? typeAllergie,
    String? gravite,
    String? symptomes,
    String? traitementUrgence,
    bool? porteeBraceletAlerte,
    DateTime? dateDecouverte,
    bool? confirmeeTest,
    String? notes,
  }) => AllergieModel(
    id: id ?? this.id,
    profilMedicalId: profilMedicalId ?? this.profilMedicalId,
    substance: substance ?? this.substance,
    typeAllergie: typeAllergie ?? this.typeAllergie,
    gravite: gravite ?? this.gravite,
    symptomes: symptomes ?? this.symptomes,
    traitementUrgence: traitementUrgence ?? this.traitementUrgence,
    porteeBraceletAlerte: porteeBraceletAlerte ?? this.porteeBraceletAlerte,
    dateDecouverte: dateDecouverte ?? this.dateDecouverte,
    confirmeeTest: confirmeeTest ?? this.confirmeeTest,
    notes: notes ?? this.notes,
  );

  @override
  List<Object?> get props => [id, substance, typeAllergie, gravite];
}

// ═══════════════════════════════════════════════════════════════════════════
//  MALADIE CHRONIQUE — table `maladies_chroniques`
// ═══════════════════════════════════════════════════════════════════════════

class MaladieChronique extends Equatable {
  final String? id;
  final String? profilMedicalId;
  final String nom;
  final String? codeCim10;
  final String? description;
  final DateTime? dateDiagnostic;
  final bool actif;
  final String? medecinDiagnostiqueur;
  final String? notes;

  /// 'legere' | 'moderee' | 'severe' | 'critique'
  final String? severite;
  final bool sousControle;

  const MaladieChronique({
    this.id,
    this.profilMedicalId,
    required this.nom,
    this.codeCim10,
    this.description,
    this.dateDiagnostic,
    this.actif = true,
    this.medecinDiagnostiqueur,
    this.notes,
    this.severite,
    this.sousControle = false,
  });

  static const List<String> severites = [
    'legere',
    'moderee',
    'severe',
    'critique',
  ];

  String get severiteLabel {
    switch (severite) {
      case 'legere':
        return 'Légère';
      case 'moderee':
        return 'Modérée';
      case 'severe':
        return 'Sévère';
      case 'critique':
        return 'Critique';
      default:
        return '—';
    }
  }

  factory MaladieChronique.fromJson(Map<String, dynamic> json) {
    return MaladieChronique(
      id: JsonHelper.parseStringNullable(json['id']),
      profilMedicalId: JsonHelper.parseStringNullable(
        json['profil_medical_id'],
      ),
      nom: JsonHelper.parseString(json['nom']),
      codeCim10: JsonHelper.parseStringNullable(json['code_cim10']),
      description: JsonHelper.parseStringNullable(json['description']),
      dateDiagnostic: JsonHelper.parseDateTimeNullable(json['date_diagnostic']),
      actif: JsonHelper.parseBool(json['actif'], true),
      medecinDiagnostiqueur: JsonHelper.parseStringNullable(
        json['medecin_diagnostiqueur'],
      ),
      notes: JsonHelper.parseStringNullable(json['notes']),
      severite: JsonHelper.parseStringNullable(json['severite']),
      sousControle: JsonHelper.parseBool(json['sous_controle']),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    if (profilMedicalId != null) 'profil_medical_id': profilMedicalId,
    'nom': nom,
    if (codeCim10 != null && codeCim10!.isNotEmpty) 'code_cim10': codeCim10,
    if (description != null && description!.isNotEmpty)
      'description': description,
    if (dateDiagnostic != null)
      'date_diagnostic': dateDiagnostic!.toIso8601String().split('T')[0],
    'actif': actif,
    if (medecinDiagnostiqueur != null && medecinDiagnostiqueur!.isNotEmpty)
      'medecin_diagnostiqueur': medecinDiagnostiqueur,
    if (notes != null && notes!.isNotEmpty) 'notes': notes,
    if (severite != null) 'severite': severite,
    'sous_controle': sousControle,
  };

  MaladieChronique copyWith({
    String? id,
    String? profilMedicalId,
    String? nom,
    String? codeCim10,
    String? description,
    DateTime? dateDiagnostic,
    bool? actif,
    String? medecinDiagnostiqueur,
    String? notes,
    String? severite,
    bool? sousControle,
  }) => MaladieChronique(
    id: id ?? this.id,
    profilMedicalId: profilMedicalId ?? this.profilMedicalId,
    nom: nom ?? this.nom,
    codeCim10: codeCim10 ?? this.codeCim10,
    description: description ?? this.description,
    dateDiagnostic: dateDiagnostic ?? this.dateDiagnostic,
    actif: actif ?? this.actif,
    medecinDiagnostiqueur: medecinDiagnostiqueur ?? this.medecinDiagnostiqueur,
    notes: notes ?? this.notes,
    severite: severite ?? this.severite,
    sousControle: sousControle ?? this.sousControle,
  );

  @override
  List<Object?> get props => [id, nom, actif, severite];
}

// ═══════════════════════════════════════════════════════════════════════════
//  MÉDICAMENT — table `medicaments`
// ═══════════════════════════════════════════════════════════════════════════

class MedicamentModel extends Equatable {
  final String? id;
  final String? profilMedicalId;
  final String nom;
  final String? dosage;
  final String? frequence;
  final String? voieAdministration;
  final DateTime? dateDebut;
  final DateTime? dateFin;
  final bool actif;
  final String? prescripteur;
  final String? indication;
  final String? effetsSecondaires;
  final String? notes;
  final String? codeAtc;
  final bool estSansOrdonnance;

  const MedicamentModel({
    this.id,
    this.profilMedicalId,
    required this.nom,
    this.dosage,
    this.frequence,
    this.voieAdministration,
    this.dateDebut,
    this.dateFin,
    this.actif = true,
    this.prescripteur,
    this.indication,
    this.effetsSecondaires,
    this.notes,
    this.codeAtc,
    this.estSansOrdonnance = false,
  });

  static const List<String> voies = [
    'orale',
    'injectable',
    'topique',
    'inhalation',
    'sublinguale',
    'rectale',
    'ophtalmique',
    'autre',
  ];

  factory MedicamentModel.fromJson(Map<String, dynamic> json) {
    return MedicamentModel(
      id: JsonHelper.parseStringNullable(json['id']),
      profilMedicalId: JsonHelper.parseStringNullable(
        json['profil_medical_id'],
      ),
      nom: JsonHelper.parseString(json['nom']),
      dosage: JsonHelper.parseStringNullable(json['dosage']),
      frequence: JsonHelper.parseStringNullable(json['frequence']),
      voieAdministration: JsonHelper.parseStringNullable(
        json['voie_administration'],
      ),
      dateDebut: JsonHelper.parseDateTimeNullable(json['date_debut']),
      dateFin: JsonHelper.parseDateTimeNullable(json['date_fin']),
      actif: JsonHelper.parseBool(json['actif'], true),
      prescripteur: JsonHelper.parseStringNullable(json['prescripteur']),
      indication: JsonHelper.parseStringNullable(json['indication']),
      effetsSecondaires: JsonHelper.parseStringNullable(
        json['effets_secondaires'],
      ),
      notes: JsonHelper.parseStringNullable(json['notes']),
      codeAtc: JsonHelper.parseStringNullable(json['code_atc']),
      estSansOrdonnance: JsonHelper.parseBool(json['est_sans_ordonnance']),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    if (profilMedicalId != null) 'profil_medical_id': profilMedicalId,
    'nom': nom,
    if (dosage != null && dosage!.isNotEmpty) 'dosage': dosage,
    if (frequence != null && frequence!.isNotEmpty) 'frequence': frequence,
    if (voieAdministration != null) 'voie_administration': voieAdministration,
    if (dateDebut != null)
      'date_debut': dateDebut!.toIso8601String().split('T')[0],
    if (dateFin != null) 'date_fin': dateFin!.toIso8601String().split('T')[0],
    'actif': actif,
    if (prescripteur != null && prescripteur!.isNotEmpty)
      'prescripteur': prescripteur,
    if (indication != null && indication!.isNotEmpty) 'indication': indication,
    if (effetsSecondaires != null && effetsSecondaires!.isNotEmpty)
      'effets_secondaires': effetsSecondaires,
    if (notes != null && notes!.isNotEmpty) 'notes': notes,
    if (codeAtc != null && codeAtc!.isNotEmpty) 'code_atc': codeAtc,
    'est_sans_ordonnance': estSansOrdonnance,
  };

  MedicamentModel copyWith({
    String? id,
    String? profilMedicalId,
    String? nom,
    String? dosage,
    String? frequence,
    String? voieAdministration,
    DateTime? dateDebut,
    DateTime? dateFin,
    bool? actif,
    String? prescripteur,
    String? indication,
    String? effetsSecondaires,
    String? notes,
    String? codeAtc,
    bool? estSansOrdonnance,
  }) => MedicamentModel(
    id: id ?? this.id,
    profilMedicalId: profilMedicalId ?? this.profilMedicalId,
    nom: nom ?? this.nom,
    dosage: dosage ?? this.dosage,
    frequence: frequence ?? this.frequence,
    voieAdministration: voieAdministration ?? this.voieAdministration,
    dateDebut: dateDebut ?? this.dateDebut,
    dateFin: dateFin ?? this.dateFin,
    actif: actif ?? this.actif,
    prescripteur: prescripteur ?? this.prescripteur,
    indication: indication ?? this.indication,
    effetsSecondaires: effetsSecondaires ?? this.effetsSecondaires,
    notes: notes ?? this.notes,
    codeAtc: codeAtc ?? this.codeAtc,
    estSansOrdonnance: estSansOrdonnance ?? this.estSansOrdonnance,
  );

  @override
  List<Object?> get props => [id, nom, dosage, actif];
}

// ═══════════════════════════════════════════════════════════════════════════
//  PROFIL MÉDICAL COMPLET — table `profils_medicaux` + relations
// ═══════════════════════════════════════════════════════════════════════════

class ProfilMedicalModel extends Equatable {
  final String? id;
  final String utilisateurId;

  // Contraintes BDD : A+|A-|B+|B-|AB+|AB-|O+|O-  (pas 'Inconnu')
  final String? groupeSanguin;

  // Contraintes BDD : M|F|autre
  final String? sexe;

  final DateTime? dateNaissance;
  final double? poidsKg;
  final double? tailleCm;
  final String? notesMedicales;
  final bool profilComplet;

  // Relations (tables séparées)
  final List<AllergieModel> allergies;
  final List<MaladieChronique> maladiesChroniques;
  final List<MedicamentModel> medicaments;

  const ProfilMedicalModel({
    this.id,
    required this.utilisateurId,
    this.groupeSanguin,
    this.sexe,
    this.dateNaissance,
    this.poidsKg,
    this.tailleCm,
    this.notesMedicales,
    this.profilComplet = false,
    this.allergies = const [],
    this.maladiesChroniques = const [],
    this.medicaments = const [],
  });

  // ── Helpers ────────────────────────────────────────────────────────────────

  static const List<String> groupesSanguins = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  static const Map<String, String> sexesLabels = {
    'M': 'Homme',
    'F': 'Femme',
    'autre': 'Autre',
  };

  int? get age {
    if (dateNaissance == null) return null;
    final now = DateTime.now();
    int a = now.year - dateNaissance!.year;
    if (now.month < dateNaissance!.month ||
        (now.month == dateNaissance!.month && now.day < dateNaissance!.day)) {
      a--;
    }
    return a;
  }

  double? get imc {
    if (poidsKg == null || tailleCm == null || tailleCm == 0) return null;
    final h = tailleCm! / 100;
    return poidsKg! / (h * h);
  }

  String get imcLabel {
    final v = imc;
    if (v == null) return '—';
    if (v < 18.5) return 'Insuffisance pondérale';
    if (v < 25) return 'Poids normal';
    if (v < 30) return 'Surpoids';
    return 'Obésité';
  }

  int get completionScore {
    int score = 0;
    if (groupeSanguin != null) score += 15;
    if (sexe != null) score += 10;
    if (dateNaissance != null) score += 15;
    if (poidsKg != null) score += 10;
    if (tailleCm != null) score += 10;
    if (allergies.isNotEmpty) score += 15;
    if (maladiesChroniques.isNotEmpty) score += 15;
    if (medicaments.isNotEmpty) score += 10;
    return score.clamp(0, 100);
  }

  // ── JSON ───────────────────────────────────────────────────────────────────

  factory ProfilMedicalModel.fromJson(Map<String, dynamic> json) {
    // ✅ Utilisation de JsonHelper.parseList pour les relations
    List<AllergieModel> parseAllergies(dynamic raw) {
      return JsonHelper.parseList(raw)
          .whereType<Map<String, dynamic>>()
          .map((e) => AllergieModel.fromJson(e))
          .toList();
    }

    List<MaladieChronique> parseMaladies(dynamic raw) {
      return JsonHelper.parseList(raw)
          .whereType<Map<String, dynamic>>()
          .map((e) => MaladieChronique.fromJson(e))
          .toList();
    }

    List<MedicamentModel> parseMedicaments(dynamic raw) {
      return JsonHelper.parseList(raw)
          .whereType<Map<String, dynamic>>()
          .map((e) => MedicamentModel.fromJson(e))
          .toList();
    }

    return ProfilMedicalModel(
      id: JsonHelper.parseStringNullable(json['id']),
      utilisateurId: JsonHelper.parseString(json['utilisateur_id']),
      groupeSanguin: JsonHelper.parseStringNullable(json['groupe_sanguin']),
      sexe: JsonHelper.parseStringNullable(json['sexe']),
      dateNaissance: JsonHelper.parseDateTimeNullable(json['date_naissance']),
      poidsKg: JsonHelper.parseDoubleNullable(json['poids_kg']),
      tailleCm: JsonHelper.parseDoubleNullable(json['taille_cm']),
      notesMedicales: JsonHelper.parseStringNullable(json['notes_medicales']),
      profilComplet: JsonHelper.parseBool(json['profil_complet']),
      allergies: parseAllergies(json['allergies']),
      maladiesChroniques: parseMaladies(json['maladies_chroniques']),
      medicaments: parseMedicaments(json['medicaments']),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'utilisateur_id': utilisateurId,
    'groupe_sanguin': groupeSanguin,
    'sexe': sexe,
    if (dateNaissance != null)
      'date_naissance': dateNaissance!.toIso8601String().split('T')[0],
    'poids_kg': poidsKg,
    'taille_cm': tailleCm,
    'notes_medicales': notesMedicales,
    'profil_complet': profilComplet,
    // Relations envoyées en jsonb (backend gère le upsert)
    'allergies': allergies.map((a) => a.toJson()).toList(),
    'maladies_chroniques': maladiesChroniques.map((m) => m.toJson()).toList(),
    'medicaments': medicaments.map((m) => m.toJson()).toList(),
  };

  ProfilMedicalModel copyWith({
    String? id,
    String? utilisateurId,
    String? groupeSanguin,
    String? sexe,
    DateTime? dateNaissance,
    double? poidsKg,
    double? tailleCm,
    String? notesMedicales,
    bool? profilComplet,
    List<AllergieModel>? allergies,
    List<MaladieChronique>? maladiesChroniques,
    List<MedicamentModel>? medicaments,
  }) => ProfilMedicalModel(
    id: id ?? this.id,
    utilisateurId: utilisateurId ?? this.utilisateurId,
    groupeSanguin: groupeSanguin ?? this.groupeSanguin,
    sexe: sexe ?? this.sexe,
    dateNaissance: dateNaissance ?? this.dateNaissance,
    poidsKg: poidsKg ?? this.poidsKg,
    tailleCm: tailleCm ?? this.tailleCm,
    notesMedicales: notesMedicales ?? this.notesMedicales,
    profilComplet: profilComplet ?? this.profilComplet,
    allergies: allergies ?? this.allergies,
    maladiesChroniques: maladiesChroniques ?? this.maladiesChroniques,
    medicaments: medicaments ?? this.medicaments,
  );

  @override
  List<Object?> get props => [
    id,
    utilisateurId,
    groupeSanguin,
    sexe,
    dateNaissance,
    poidsKg,
    tailleCm,
    allergies,
    maladiesChroniques,
    medicaments,
  ];
}
