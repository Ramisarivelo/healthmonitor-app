import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/i_admin_dashboard_repository.dart';
import 'admin_dashboard_event.dart';
import 'admin_dashboard_state.dart';

/// BLoC du tableau de bord administrateur.
///
/// Dépend uniquement de [IAdminDashboardRepository] (interface).
/// Résolu via GetIt — voir injection_container.dart.
class AdminDashboardBloc
    extends Bloc<AdminDashboardEvent, AdminDashboardState> {
  final IAdminDashboardRepository _repository;

  AdminDashboardBloc({required IAdminDashboardRepository repository})
    : _repository = repository,
      super(const AdminDashboardInitial()) {
    on<LoadAdminDashboard>(_onLoad);
    on<RefreshAdminDashboard>(_onRefresh);
    on<LoadActivitesRecentes>(_onLoadActivites);
  }

  // ── Chargement initial ──────────────────────────────────────────────────

  Future<void> _onLoad(
    LoadAdminDashboard event,
    Emitter<AdminDashboardState> emit,
  ) async {
    emit(const AdminDashboardLoading());
    try {
      final dashboard = await _repository.fetchDashboard();
      emit(AdminDashboardLoaded(dashboard: dashboard));
    } catch (e) {
      emit(AdminDashboardError(_nettoyer(e)));
    }
  }

  // ── Rafraîchissement silencieux ─────────────────────────────────────────

  Future<void> _onRefresh(
    RefreshAdminDashboard event,
    Emitter<AdminDashboardState> emit,
  ) async {
    // Marque isRefreshing=true pour afficher l'indicateur dans l'AppBar
    if (state is AdminDashboardLoaded) {
      emit((state as AdminDashboardLoaded).copyWith(isRefreshing: true));
    }
    try {
      final dashboard = await _repository.fetchDashboard();
      emit(AdminDashboardLoaded(dashboard: dashboard));
    } catch (e) {
      // Garde les données précédentes visibles, signale l'erreur discrètement
      if (state is AdminDashboardLoaded) {
        emit((state as AdminDashboardLoaded).copyWith(isRefreshing: false));
      } else {
        emit(AdminDashboardError(_nettoyer(e)));
      }
    }
  }

  // ── Rechargement ciblé des activités ───────────────────────────────────

  Future<void> _onLoadActivites(
    LoadActivitesRecentes event,
    Emitter<AdminDashboardState> emit,
  ) async {
    if (state is! AdminDashboardLoaded) return;
    final current = state as AdminDashboardLoaded;
    try {
      final activites = await _repository.fetchActivitesRecentes(
        nombre: event.nombre,
      );
      emit(
        current.copyWith(
          dashboard: current.dashboard.copyWithActivites(activites),
        ),
      );
    } catch (_) {
      // Erreur non fatale — on conserve les données affichées
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────

  String _nettoyer(Object e) =>
      e.toString().replaceFirst('Exception: ', '').trim();
}
