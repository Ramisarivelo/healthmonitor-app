import 'package:equatable/equatable.dart';
import '../../data/models/parametre_vital_model.dart';

abstract class ParametreVitalEvent extends Equatable {
  const ParametreVitalEvent();

  @override
  List<Object?> get props => [];
}

// ── Historique ──────────────────────────────────────────────────────────────────

class LoadHistorique extends ParametreVitalEvent {
  final String patientId;
  final String? type;
  final String? dateDebut;
  final String? dateFin;
  final String? niveauAlerte;

  const LoadHistorique(
    this.patientId, {
    this.type,
    this.dateDebut,
    this.dateFin,
    this.niveauAlerte,
  });

  @override
  List<Object?> get props => [
    patientId,
    type,
    dateDebut,
    dateFin,
    niveauAlerte,
  ];
}

// ── CRUD ────────────────────────────────────────────────────────────────────────

class AjouterMesure extends ParametreVitalEvent {
  final String patientId;
  final ParametreVitalModel mesure;

  const AjouterMesure(this.patientId, this.mesure);

  @override
  List<Object?> get props => [patientId, mesure];
}

class SupprimerMesure extends ParametreVitalEvent {
  final String mesureId;

  const SupprimerMesure(this.mesureId);

  @override
  List<Object?> get props => [mesureId];
}

// ── Dashboard ──────────────────────────────────────────────────────────────────

class LoadDashboard extends ParametreVitalEvent {
  final String patientId;

  const LoadDashboard(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

// ── Statistiques ───────────────────────────────────────────────────────────────

class LoadStatistiques extends ParametreVitalEvent {
  final String patientId;
  final String type;
  final String? dateDebut;
  final String? dateFin;

  const LoadStatistiques(
    this.patientId,
    this.type, {
    this.dateDebut,
    this.dateFin,
  });

  @override
  List<Object?> get props => [patientId, type, dateDebut, dateFin];
}

// ── Graphique ──────────────────────────────────────────────────────────────────

class LoadGraphique extends ParametreVitalEvent {
  final String patientId;
  final String type;
  final String? dateDebut;
  final String? dateFin;

  const LoadGraphique(
    this.patientId,
    this.type, {
    this.dateDebut,
    this.dateFin,
  });

  @override
  List<Object?> get props => [patientId, type, dateDebut, dateFin];
}
