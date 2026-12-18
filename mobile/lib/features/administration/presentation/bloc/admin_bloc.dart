import 'package:flutter_bloc/flutter_bloc.dart';
import 'admin_event.dart';
import 'admin_state.dart';
import '../../data/repositories/administration_repository.dart';

class AdminBloc extends Bloc<AdminEvent, AdminState> {
  final AdministrationRepository repository;

  AdminBloc({required this.repository}) : super(const AdminState()) {
    on<LoadAdminDataEvent>(_onLoadAdminData);
    on<LoadLogsSystemeEvent>(_onLoadLogsSysteme);
    on<LoadLogsAuditEvent>(_onLoadLogsAudit);
    on<LoadRequetesApiEvent>(_onLoadRequetesApi);
    on<UpdateConfigNotificationsEvent>(_onUpdateConfigNotifications);
    on<UpdateConfigSecuriteEvent>(_onUpdateConfigSecurite);
  }

  Future<void> _onLoadAdminData(
    LoadAdminDataEvent event,
    Emitter<AdminState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearMessages: true));
    try {
      final configNotif = await repository.getConfigNotifications();
      final configSec = await repository.getConfigSecurite();

      emit(
        state.copyWith(
          isLoading: false,
          configNotifications: configNotif,
          configSecurite: configSec,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onLoadLogsSysteme(
    LoadLogsSystemeEvent event,
    Emitter<AdminState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    try {
      final logs = await repository.getLogsSysteme();
      emit(state.copyWith(isLoading: false, logsSysteme: logs));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onLoadLogsAudit(
    LoadLogsAuditEvent event,
    Emitter<AdminState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    try {
      final logs = await repository.getLogsAudit();
      emit(state.copyWith(isLoading: false, logsAudit: logs));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onLoadRequetesApi(
    LoadRequetesApiEvent event,
    Emitter<AdminState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    try {
      final reqs = await repository.getRequetesApi();
      emit(state.copyWith(isLoading: false, requetesApi: reqs));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onUpdateConfigNotifications(
    UpdateConfigNotificationsEvent event,
    Emitter<AdminState> emit,
  ) async {
    emit(state.copyWith(isConfigUpdating: true, clearMessages: true));
    try {
      await repository.updateConfigNotifications(event.config);
      emit(
        state.copyWith(
          isConfigUpdating: false,
          configNotifications: event.config,
          updateSuccessMessage:
              'Configuration des notifications mise à jour avec succès.',
        ),
      );
    } catch (e) {
      emit(state.copyWith(isConfigUpdating: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onUpdateConfigSecurite(
    UpdateConfigSecuriteEvent event,
    Emitter<AdminState> emit,
  ) async {
    emit(state.copyWith(isConfigUpdating: true, clearMessages: true));
    try {
      await repository.updateConfigSecurite(event.config);
      emit(
        state.copyWith(
          isConfigUpdating: false,
          configSecurite: event.config,
          updateSuccessMessage:
              'Configuration de sécurité mise à jour avec succès.',
        ),
      );
    } catch (e) {
      emit(state.copyWith(isConfigUpdating: false, errorMessage: e.toString()));
    }
  }
}
