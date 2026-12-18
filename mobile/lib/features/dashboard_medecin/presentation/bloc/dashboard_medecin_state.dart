import 'package:equatable/equatable.dart';
import '../../data/models/dashboard_medecin_models.dart';

abstract class DashboardMedecinState extends Equatable {
  const DashboardMedecinState();

  @override
  List<Object?> get props => [];
}

class DashboardMedecinInitial extends DashboardMedecinState {}

class DashboardMedecinLoading extends DashboardMedecinState {}

/// Dashboard principal chargé
class DashboardMedecinLoaded extends DashboardMedecinState {
  final DashboardMedecinStatistiques statistiques;
  final List<PatientResumeMedecin> patients;
  final List<AlerteResumeMedecin> alertesUrgentes;

  const DashboardMedecinLoaded({
    required this.statistiques,
    required this.patients,
    required this.alertesUrgentes,
  });

  @override
  List<Object?> get props => [statistiques, patients, alertesUrgentes];
}

/// Liste d'alertes chargées (onglet alertes)
class AlertesLoaded extends DashboardMedecinState {
  final List<AlerteResumeMedecin> alertes;
  const AlertesLoaded(this.alertes);

  @override
  List<Object?> get props => [alertes];
}

/// Demandes d'affectation chargées
class DemandesAffectationLoaded extends DashboardMedecinState {
  final List<DemandeAffectation> demandes;
  const DemandesAffectationLoaded(this.demandes);

  @override
  List<Object?> get props => [demandes];
}

/// Détail d'un patient chargé
class DetailPatientLoaded extends DashboardMedecinState {
  final PatientDetailMedecin detail;
  const DetailPatientLoaded(this.detail);

  @override
  List<Object?> get props => [detail];
}

/// Seuils d'un patient chargés
class SeuilsLoaded extends DashboardMedecinState {
  final List<SeuilVital> seuils;
  final String patientId;
  const SeuilsLoaded({required this.seuils, required this.patientId});

  @override
  List<Object?> get props => [patientId, seuils];
}

/// Opération réussie (traitement alerte, demande, sauvegarde seuils…)
class DashboardMedecinSuccess extends DashboardMedecinState {
  final String message;
  const DashboardMedecinSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

/// Erreur
class DashboardMedecinError extends DashboardMedecinState {
  final String message;
  const DashboardMedecinError(this.message);

  @override
  List<Object?> get props => [message];
}
