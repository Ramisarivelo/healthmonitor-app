import 'package:equatable/equatable.dart';
import '../../data/models/parametre_vital_model.dart';

abstract class ParametreVitalState extends Equatable {
  const ParametreVitalState();

  @override
  List<Object?> get props => [];
}

class ParametreVitalInitial extends ParametreVitalState {}

class ParametreVitalLoading extends ParametreVitalState {}

// ── Historique chargé ──────────────────────────────────────────────────────────

class ParametreVitalLoaded extends ParametreVitalState {
  final List<ParametreVitalModel> historique;
  final Map<String, dynamic> tendances;

  const ParametreVitalLoaded({
    required this.historique,
    this.tendances = const {},
  });

  @override
  List<Object?> get props => [historique, tendances];
}

// ── Dashboard chargé ───────────────────────────────────────────────────────────

class ParametreVitalDashboardLoaded extends ParametreVitalState {
  final Map<String, dynamic> dashboard;

  const ParametreVitalDashboardLoaded(this.dashboard);

  @override
  List<Object?> get props => [dashboard];
}

// ── Statistiques chargées ──────────────────────────────────────────────────────

class ParametreVitalStatistiquesLoaded extends ParametreVitalState {
  final Map<String, dynamic> statistiques;

  const ParametreVitalStatistiquesLoaded(this.statistiques);

  @override
  List<Object?> get props => [statistiques];
}

// ── Graphique chargé ───────────────────────────────────────────────────────────

class ParametreVitalGraphiqueLoaded extends ParametreVitalState {
  final Map<String, dynamic> graphique;

  const ParametreVitalGraphiqueLoaded(this.graphique);

  @override
  List<Object?> get props => [graphique];
}

// ── Action succès ─────────────────────────────────────────────────────────────

class ParametreVitalActionSuccess extends ParametreVitalState {
  final String message;

  const ParametreVitalActionSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

// ── Erreur ─────────────────────────────────────────────────────────────────────

class ParametreVitalError extends ParametreVitalState {
  final String message;

  const ParametreVitalError(this.message);

  @override
  List<Object?> get props => [message];
}
