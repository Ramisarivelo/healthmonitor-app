import 'package:equatable/equatable.dart';
import '../../data/models/patient_dashboard_model.dart';
import '../../data/models/vital_sign_model.dart';
import '../../data/models/patient_alert_model.dart';

abstract class PatientState extends Equatable {
  const PatientState();

  @override
  List<Object?> get props => [];
}

class PatientInitial extends PatientState {}

class PatientLoading extends PatientState {}

/// Dashboard chargé avec succès
class PatientDashboardLoaded extends PatientState {
  final PatientDashboardModel dashboardData;

  const PatientDashboardLoaded(this.dashboardData);

  @override
  List<Object?> get props => [dashboardData];
}

/// Historique des constantes chargé
class PatientVitalHistoryLoaded extends PatientState {
  final List<VitalSignModel> history;

  const PatientVitalHistoryLoaded(this.history);

  @override
  List<Object?> get props => [history];
}

/// Alertes chargées
class PatientAlertsLoaded extends PatientState {
  final List<PatientAlertModel> alerts;

  const PatientAlertsLoaded(this.alerts);

  @override
  List<Object?> get props => [alerts];
}

/// Opération réussie (enregistrement mesure, acquittement, etc.)
class PatientSuccess extends PatientState {
  final String message;

  const PatientSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

/// Erreur
class PatientError extends PatientState {
  final String message;

  const PatientError(this.message);

  @override
  List<Object?> get props => [message];
}
