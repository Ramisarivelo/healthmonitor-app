import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/famille_dashboard_models.dart';
import '../../data/repositories/famille_repository.dart';
import 'famille_event.dart';

// ── States ────────────────────────────────────────────────────────────────────

abstract class FamilleState {
  const FamilleState();
}

class FamilleInitial extends FamilleState {
  const FamilleInitial();
}

class FamilleLoading extends FamilleState {
  const FamilleLoading();
}

class FamilleDashboardSuccess extends FamilleState {
  final List<PatientSuiviModel> proches;
  final List<AlerteFamilleModel> alertes;
  final PatientSuiviModel? procheSelectionne;

  const FamilleDashboardSuccess({
    required this.proches,
    required this.alertes,
    this.procheSelectionne,
  });

  int get nbAlertesNonVues => alertes.where((a) => !a.vue).length;
  int get nbUrgences => proches.where((p) => p.estEnUrgence).length;

  FamilleDashboardSuccess copyWith({
    List<PatientSuiviModel>? proches,
    List<AlerteFamilleModel>? alertes,
    PatientSuiviModel? procheSelectionne,
    bool clearSelection = false,
  }) {
    return FamilleDashboardSuccess(
      proches: proches ?? this.proches,
      alertes: alertes ?? this.alertes,
      procheSelectionne: clearSelection
          ? null
          : (procheSelectionne ?? this.procheSelectionne),
    );
  }
}

class FamilleDetailLoading extends FamilleState {
  final FamilleDashboardSuccess previous;
  const FamilleDetailLoading({required this.previous});
}

class FamilleError extends FamilleState {
  final String message;
  const FamilleError({required this.message});
}

// ── BLoC ──────────────────────────────────────────────────────────────────────

class FamilleBloc extends Bloc<FamilleEvent, FamilleState> {
  final IFamilleRepository repository;

  FamilleBloc({required this.repository}) : super(const FamilleInitial()) {
    on<FamilleDashboardLoaded>(_onLoaded);
    on<FamilleDashboardRefreshed>(_onRefreshed);
    on<FamilleProcheSelectionne>(_onProcheSelectionne);
    on<FamilleAlertesChargees>(_onAlertesChargees);
    on<FamilleAlerteMarqueeVue>(_onAlerteMarqueeVue);
  }

  // ── CORRECTIF : Suppression du token ───────────────────────────────────────

  Future<void> _onLoaded(
    FamilleDashboardLoaded event,
    Emitter<FamilleState> emit,
  ) async {
    emit(const FamilleLoading());
    await _chargerDashboard(emit);
  }

  Future<void> _onRefreshed(
    FamilleDashboardRefreshed event,
    Emitter<FamilleState> emit,
  ) async {
    await _chargerDashboard(emit);
  }

  Future<void> _onProcheSelectionne(
    FamilleProcheSelectionne event,
    Emitter<FamilleState> emit,
  ) async {
    final current = state;
    if (current is FamilleDashboardSuccess) {
      emit(FamilleDetailLoading(previous: current));
      try {
        final detail = await repository.obtenirDetailProche(event.patientId);
        emit(current.copyWith(procheSelectionne: detail));
      } catch (e) {
        emit(current);
      }
    }
  }

  Future<void> _onAlertesChargees(
    FamilleAlertesChargees event,
    Emitter<FamilleState> emit,
  ) async {
    final current = state;
    if (current is FamilleDashboardSuccess) {
      try {
        final alertes = await repository.obtenirAlertes(
          nonVuesSeulement: event.nonVuesSeulement,
        );
        emit(current.copyWith(alertes: alertes));
      } catch (_) {}
    }
  }

  Future<void> _onAlerteMarqueeVue(
    FamilleAlerteMarqueeVue event,
    Emitter<FamilleState> emit,
  ) async {
    final current = state;
    if (current is FamilleDashboardSuccess) {
      try {
        await repository.marquerAlerteVue(event.alerteId);
        // Mise à jour locale immédiate
        final alertesMaj = current.alertes.map((a) {
          return a.id == event.alerteId
              ? AlerteFamilleModel(
                  id: a.id,
                  patientId: a.patientId,
                  patientNom: a.patientNom,
                  type: a.type,
                  message: a.message,
                  createdAt: a.createdAt,
                  vue: true,
                )
              : a;
        }).toList();
        emit(current.copyWith(alertes: alertesMaj));
      } catch (_) {}
    }
  }

  Future<void> _chargerDashboard(Emitter<FamilleState> emit) async {
    try {
      final results = await Future.wait([
        repository.obtenirMesProches(),
        repository.obtenirAlertes(),
      ]);
      emit(
        FamilleDashboardSuccess(
          proches: results[0] as List<PatientSuiviModel>,
          alertes: results[1] as List<AlerteFamilleModel>,
        ),
      );
    } catch (e) {
      emit(FamilleError(message: e.toString()));
    }
  }
}
