import 'package:equatable/equatable.dart';
import '../../../domain/entities/admin_dashboard_entity.dart';

/// États possibles du BLoC dashboard administrateur.
abstract class AdminDashboardState extends Equatable {
  const AdminDashboardState();

  @override
  List<Object?> get props => [];
}

/// État initial — avant tout chargement.
class AdminDashboardInitial extends AdminDashboardState {
  const AdminDashboardInitial();
}

/// Chargement en cours (premier chargement — affiche le spinner).
class AdminDashboardLoading extends AdminDashboardState {
  const AdminDashboardLoading();
}

/// Données chargées avec succès — le dashboard peut s'afficher.
class AdminDashboardLoaded extends AdminDashboardState {
  final AdminDashboardEntity dashboard;

  /// true pendant un refresh silencieux (les données restent visibles).
  final bool isRefreshing;

  const AdminDashboardLoaded({
    required this.dashboard,
    this.isRefreshing = false,
  });

  AdminDashboardLoaded copyWith({
    AdminDashboardEntity? dashboard,
    bool? isRefreshing,
  }) {
    return AdminDashboardLoaded(
      dashboard: dashboard ?? this.dashboard,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [dashboard, isRefreshing];
}

/// Erreur de chargement — affiche un message et un bouton réessayer.
class AdminDashboardError extends AdminDashboardState {
  final String message;

  const AdminDashboardError(this.message);

  @override
  List<Object?> get props => [message];
}
