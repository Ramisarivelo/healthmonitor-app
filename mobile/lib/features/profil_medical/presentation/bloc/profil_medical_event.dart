import 'package:equatable/equatable.dart';
import '../../data/models/profil_medical_model.dart';

abstract class ProfilMedicalEvent extends Equatable {
  const ProfilMedicalEvent();

  @override
  List<Object?> get props => [];
}

class LoadProfilMedical extends ProfilMedicalEvent {
  final String utilisateurId;

  const LoadProfilMedical(this.utilisateurId);

  @override
  List<Object?> get props => [utilisateurId];
}

class SaveProfilMedical extends ProfilMedicalEvent {
  final String utilisateurId;
  final ProfilMedicalModel profilMedical;

  const SaveProfilMedical({
    required this.utilisateurId,
    required this.profilMedical,
  });

  @override
  List<Object?> get props => [utilisateurId, profilMedical];
}

class DeleteProfilMedical extends ProfilMedicalEvent {
  final String utilisateurId;

  const DeleteProfilMedical(this.utilisateurId);

  @override
  List<Object?> get props => [utilisateurId];
}

// ═══════════════════════════════════════════════════════════════════════════
//  ALLERGIES
// ═══════════════════════════════════════════════════════════════════════════

class AddAllergie extends ProfilMedicalEvent {
  final String profilId;
  final AllergieModel allergie;

  const AddAllergie({required this.profilId, required this.allergie});

  @override
  List<Object?> get props => [profilId, allergie];
}

class UpdateAllergie extends ProfilMedicalEvent {
  final String profilId;
  final AllergieModel allergie;

  const UpdateAllergie({required this.profilId, required this.allergie});

  @override
  List<Object?> get props => [profilId, allergie];
}

class DeleteAllergie extends ProfilMedicalEvent {
  final String profilId;
  final String allergieId;

  const DeleteAllergie({required this.profilId, required this.allergieId});

  @override
  List<Object?> get props => [profilId, allergieId];
}

// ═══════════════════════════════════════════════════════════════════════════
//  MALADIES CHRONIQUES
// ═══════════════════════════════════════════════════════════════════════════

class AddMaladie extends ProfilMedicalEvent {
  final String profilId;
  final MaladieChronique maladie;

  const AddMaladie({required this.profilId, required this.maladie});

  @override
  List<Object?> get props => [profilId, maladie];
}

class UpdateMaladie extends ProfilMedicalEvent {
  final String profilId;
  final MaladieChronique maladie;

  const UpdateMaladie({required this.profilId, required this.maladie});

  @override
  List<Object?> get props => [profilId, maladie];
}

class DeleteMaladie extends ProfilMedicalEvent {
  final String profilId;
  final String maladieId;

  const DeleteMaladie({required this.profilId, required this.maladieId});

  @override
  List<Object?> get props => [profilId, maladieId];
}

// ═══════════════════════════════════════════════════════════════════════════
//  MÉDICAMENTS
// ═══════════════════════════════════════════════════════════════════════════

class AddMedicament extends ProfilMedicalEvent {
  final String profilId;
  final MedicamentModel medicament;

  const AddMedicament({required this.profilId, required this.medicament});

  @override
  List<Object?> get props => [profilId, medicament];
}

class UpdateMedicament extends ProfilMedicalEvent {
  final String profilId;
  final MedicamentModel medicament;

  const UpdateMedicament({required this.profilId, required this.medicament});

  @override
  List<Object?> get props => [profilId, medicament];
}

class DeleteMedicament extends ProfilMedicalEvent {
  final String profilId;
  final String medicamentId;

  const DeleteMedicament({required this.profilId, required this.medicamentId});

  @override
  List<Object?> get props => [profilId, medicamentId];
}
