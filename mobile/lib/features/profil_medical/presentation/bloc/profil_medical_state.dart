import 'package:equatable/equatable.dart';
import '../../data/models/profil_medical_model.dart';

abstract class ProfilMedicalState extends Equatable {
  const ProfilMedicalState();

  @override
  List<Object?> get props => [];
}

/// État initial avant tout chargement
class ProfilMedicalInitial extends ProfilMedicalState {}

/// Chargement principal (profil)
class ProfilMedicalLoading extends ProfilMedicalState {}

/// Chargement secondaire (opération sur une relation : allergie, maladie, médicament)
/// Permet de ne pas effacer l'affichage du profil pendant un CRUD de relation
class ProfilMedicalSubLoading extends ProfilMedicalState {}

/// Profil chargé avec succès
class ProfilMedicalLoaded extends ProfilMedicalState {
  final ProfilMedicalModel profilMedical;

  const ProfilMedicalLoaded(this.profilMedical);

  @override
  List<Object?> get props => [profilMedical];
}

/// Profil inexistant pour cet utilisateur (404 ou première connexion)
class ProfilMedicalEmpty extends ProfilMedicalState {
  final String utilisateurId;

  const ProfilMedicalEmpty(this.utilisateurId);

  @override
  List<Object?> get props => [utilisateurId];
}

/// Profil sauvegardé (create ou update)
class ProfilMedicalSaved extends ProfilMedicalState {
  final ProfilMedicalModel profilMedical;

  const ProfilMedicalSaved(this.profilMedical);

  @override
  List<Object?> get props => [profilMedical];
}

/// Profil supprimé
class ProfilMedicalDeleted extends ProfilMedicalState {}

/// Opération CRUD sur une relation réussie (allergie, maladie, médicament)
class ProfilMedicalRelationSuccess extends ProfilMedicalState {
  final String message;

  const ProfilMedicalRelationSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

/// Erreur (réseau, validation backend, etc.)
class ProfilMedicalError extends ProfilMedicalState {
  final String message;

  const ProfilMedicalError(this.message);

  @override
  List<Object?> get props => [message];
}
