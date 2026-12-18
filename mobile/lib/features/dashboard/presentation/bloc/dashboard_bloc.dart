import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_flutter/features/dashboard/data/repositories/dashboard_repository.dart';
import 'dashboard_event.dart';
import 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final DashboardRepository repository;

  DashboardBloc({required this.repository}) : super(DashboardInitial()) {
    on<LoadDashboard>(_onLoadDashboard);
    on<AjouterMesureManuelle>(_onAjouterMesureManuelle);
  }

  Future<void> _onLoadDashboard(
    LoadDashboard event,
    Emitter<DashboardState> emit,
  ) async {
    emit(DashboardLoading());
    try {
      final dashboard = await repository.getDashboard();
      emit(DashboardLoaded(dashboard: dashboard));
    } catch (e) {
      emit(DashboardError(message: e.toString()));
    }
  }

  Future<void> _onAjouterMesureManuelle(
    AjouterMesureManuelle event,
    Emitter<DashboardState> emit,
  ) async {
    emit(DashboardLoading());
    try {
      await repository.ajouterMesure(event.donnees);
      emit(
        const DashboardActionSuccess(
          message: 'Mesure enregistrée avec succès.',
        ),
      );
      add(LoadDashboard());
    } catch (e) {
      emit(DashboardError(message: e.toString()));
    }
  }
}
