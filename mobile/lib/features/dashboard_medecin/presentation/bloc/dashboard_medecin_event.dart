import 'package:equatable/equatable.dart';

abstract class DashboardMedecinEvent extends Equatable {
  const DashboardMedecinEvent();

  @override
  List<Object?> get props => [];
}

/// Chargement initial du dashboard (stats + patients + alertes urgentes)
class LoadDashboard extends DashboardMedecinEvent {
  const LoadDashboard();
}

/// Rafraîchissement silencieux (pas de spinner global)
class RefreshDashboard extends DashboardMedecinEvent {
  const RefreshDashboard();
}

/// Recherche dans la liste des patients (filtre côté serveur)
class SearchPatients extends DashboardMedecinEvent {
  final String query;
  const SearchPatients(this.query);

  @override
  List<Object?> get props => [query];
}

/// Chargement des alertes (avec filtres optionnels)
class LoadAlertes extends DashboardMedecinEvent {
  final String? statut;
  final String? niveau;
  const LoadAlertes({this.statut, this.niveau});

  @override
  List<Object?> get props => [statut, niveau];
}

/// Traitement d'une alerte : acquitter | resoudre | faux_positif
class TraiterAlerte extends DashboardMedecinEvent {
  final String alerteId;

  /// 'acquitter' | 'resoudre' | 'faux_positif'
  final String action;
  final String? note;

  const TraiterAlerte({
    required this.alerteId,
    required this.action,
    this.note,
  });

  @override
  List<Object?> get props => [alerteId, action];
}

/// Chargement des demandes d'affectation en attente
class LoadDemandesAffectation extends DashboardMedecinEvent {
  const LoadDemandesAffectation();
}

/// Accepter ou refuser une demande d'affectation
class TraiterDemandeAffectation extends DashboardMedecinEvent {
  final String patientId;
  final bool accepter;

  const TraiterDemandeAffectation({
    required this.patientId,
    required this.accepter,
  });

  @override
  List<Object?> get props => [patientId, accepter];
}

/// Chargement du détail d'un patient
class LoadDetailPatient extends DashboardMedecinEvent {
  final String patientId;
  const LoadDetailPatient(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

/// Chargement des seuils d'un patient
class LoadSeuils extends DashboardMedecinEvent {
  final String patientId;
  const LoadSeuils(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

/// Sauvegarde des seuils d'un patient
class SaveSeuils extends DashboardMedecinEvent {
  final String patientId;
  final List<dynamic> seuils; // List<SeuilVital>

  const SaveSeuils({required this.patientId, required this.seuils});

  @override
  List<Object?> get props => [patientId];
}
