import 'package:equatable/equatable.dart';
import '../../../users/medecin/data/models/medecin_model.dart';
import '../../data/repositories/affectation_repository.dart';

abstract class AffectationState extends Equatable {
  const AffectationState();
  @override
  List<Object?> get props => [];
}

class AffectationInitial extends AffectationState {}

class AffectationLoading extends AffectationState {}

/// Liste des médecins chargée + relation courante du patient
class MedecinsLoaded extends AffectationState {
  final List<MedecinModel> medecins;

  /// Relation courante avec le médecin actif/en attente (null = aucune)
  final RelationMedecin? relationCourante;

  const MedecinsLoaded({required this.medecins, this.relationCourante});

  @override
  List<Object?> get props => [medecins, relationCourante];
}

/// Demande envoyée avec succès — le médecin a été notifié
class DemandeEnvoyee extends AffectationState {
  final String medecinId;
  final String medecinNom;
  const DemandeEnvoyee({required this.medecinId, required this.medecinNom});

  @override
  List<Object?> get props => [medecinId, medecinNom];
}

/// Demande annulée avec succès
class DemandeAnnulee extends AffectationState {
  const DemandeAnnulee();
}

/// Statut d'une demande chargé
class StatutDemandeCharge extends AffectationState {
  final String medecinId;
  final String statut;
  const StatutDemandeCharge({required this.medecinId, required this.statut});

  @override
  List<Object?> get props => [medecinId, statut];
}

class AffectationSuccess extends AffectationState {
  final String message;
  const AffectationSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class AffectationError extends AffectationState {
  final String message;
  const AffectationError(this.message);

  @override
  List<Object?> get props => [message];
}
