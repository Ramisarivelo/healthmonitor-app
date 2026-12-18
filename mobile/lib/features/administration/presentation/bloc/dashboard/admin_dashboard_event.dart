import 'package:equatable/equatable.dart';

/// Événements du BLoC dashboard administrateur.
abstract class AdminDashboardEvent extends Equatable {
  const AdminDashboardEvent();

  @override
  List<Object?> get props => [];
}

/// Chargement initial ou rechargement complet du dashboard.
class LoadAdminDashboard extends AdminDashboardEvent {
  const LoadAdminDashboard();
}

/// Rafraîchissement silencieux (sans indicateur de chargement).
/// Utilisé par le Timer de rafraîchissement automatique.
class RefreshAdminDashboard extends AdminDashboardEvent {
  const RefreshAdminDashboard();
}

/// Rechargement des activités récentes uniquement.
class LoadActivitesRecentes extends AdminDashboardEvent {
  final int nombre;
  const LoadActivitesRecentes({this.nombre = 10});

  @override
  List<Object?> get props => [nombre];
}
