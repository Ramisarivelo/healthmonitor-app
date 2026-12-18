import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/dashboard_medecin_repository.dart';
import '../../data/models/dashboard_medecin_models.dart';
import 'dashboard_medecin_event.dart';
import 'dashboard_medecin_state.dart';

class DashboardMedecinBloc
    extends Bloc<DashboardMedecinEvent, DashboardMedecinState> {
  final DashboardMedecinRepository repository;

  DashboardMedecinBloc({required this.repository})
    : super(DashboardMedecinInitial()) {
    on<LoadDashboard>(_onLoadDashboard);
    on<RefreshDashboard>(_onRefreshDashboard);
    on<SearchPatients>(_onSearchPatients);
    on<LoadAlertes>(_onLoadAlertes);
    on<TraiterAlerte>(_onTraiterAlerte);
    on<LoadDemandesAffectation>(_onLoadDemandes);
    on<TraiterDemandeAffectation>(_onTraiterDemande);
    on<LoadDetailPatient>(_onLoadDetailPatient);
    on<LoadSeuils>(_onLoadSeuils);
    on<SaveSeuils>(_onSaveSeuils);
  }

  // ── Handlers ───────────────────────────────────────────────────────────────

  Future<void> _onLoadDashboard(
    LoadDashboard event,
    Emitter<DashboardMedecinState> emit,
  ) async {
    emit(DashboardMedecinLoading());
    try {
      final payload = await repository.fetchDashboard();
      emit(
        DashboardMedecinLoaded(
          statistiques: payload.statistiques,
          patients: payload.patients,
          alertesUrgentes: payload.alertesUrgentes,
        ),
      );
    } catch (e) {
      emit(DashboardMedecinError(_msg(e)));
    }
  }

  Future<void> _onRefreshDashboard(
    RefreshDashboard event,
    Emitter<DashboardMedecinState> emit,
  ) async {
    // Pas de loading pour ne pas clignoter l'UI
    try {
      final payload = await repository.fetchDashboard();
      emit(
        DashboardMedecinLoaded(
          statistiques: payload.statistiques,
          patients: payload.patients,
          alertesUrgentes: payload.alertesUrgentes,
        ),
      );
    } catch (e) {
      emit(DashboardMedecinError(_msg(e)));
    }
  }

  Future<void> _onSearchPatients(
    SearchPatients event,
    Emitter<DashboardMedecinState> emit,
  ) async {
    emit(DashboardMedecinLoading());
    try {
      final patients = await repository.fetchPatients(
        recherche: event.query.trim().isEmpty ? null : event.query,
      );
      // On doit conserver les stats — si l'état précédent est loaded, on réutilise
      // Sinon on recharge tout
      emit(
        DashboardMedecinLoaded(
          statistiques: state is DashboardMedecinLoaded
              ? (state as DashboardMedecinLoaded).statistiques
              : const DashboardMedecinStatistiques(),
          patients: patients,
          alertesUrgentes: state is DashboardMedecinLoaded
              ? (state as DashboardMedecinLoaded).alertesUrgentes
              : const [],
        ),
      );
    } catch (e) {
      emit(DashboardMedecinError(_msg(e)));
    }
  }

  Future<void> _onLoadAlertes(
    LoadAlertes event,
    Emitter<DashboardMedecinState> emit,
  ) async {
    emit(DashboardMedecinLoading());
    try {
      final alertes = await repository.fetchAlertes(
        statut: event.statut,
        niveau: event.niveau,
      );
      emit(AlertesLoaded(alertes));
    } catch (e) {
      emit(DashboardMedecinError(_msg(e)));
    }
  }

  Future<void> _onTraiterAlerte(
    TraiterAlerte event,
    Emitter<DashboardMedecinState> emit,
  ) async {
    try {
      await repository.traiterAlerte(
        event.alerteId,
        event.action,
        note: event.note,
      );
      final label = _actionLabel(event.action);
      emit(DashboardMedecinSuccess('Alerte $label avec succès.'));
      // Recharger les alertes automatiquement
      add(const LoadAlertes());
    } catch (e) {
      emit(DashboardMedecinError(_msg(e)));
    }
  }

  Future<void> _onLoadDemandes(
    LoadDemandesAffectation event,
    Emitter<DashboardMedecinState> emit,
  ) async {
    emit(DashboardMedecinLoading());
    try {
      final demandes = await repository.fetchDemandesAffectation();
      emit(DemandesAffectationLoaded(demandes));
    } catch (e) {
      emit(DashboardMedecinError(_msg(e)));
    }
  }

  Future<void> _onTraiterDemande(
    TraiterDemandeAffectation event,
    Emitter<DashboardMedecinState> emit,
  ) async {
    try {
      await repository.traiterDemandeAffectation(
        event.patientId,
        event.accepter,
      );
      final msg = event.accepter
          ? 'Demande acceptée. Le patient est maintenant sous votre suivi.'
          : 'Demande refusée.';
      emit(DashboardMedecinSuccess(msg));
      // Recharger les demandes
      add(const LoadDemandesAffectation());
    } catch (e) {
      emit(DashboardMedecinError(_msg(e)));
    }
  }

  Future<void> _onLoadDetailPatient(
    LoadDetailPatient event,
    Emitter<DashboardMedecinState> emit,
  ) async {
    emit(DashboardMedecinLoading());
    try {
      final detail = await repository.fetchDetailPatient(event.patientId);
      emit(DetailPatientLoaded(detail));
    } catch (e) {
      emit(DashboardMedecinError(_msg(e)));
    }
  }

  Future<void> _onLoadSeuils(
    LoadSeuils event,
    Emitter<DashboardMedecinState> emit,
  ) async {
    emit(DashboardMedecinLoading());
    try {
      final seuils = await repository.fetchSeuils(event.patientId);
      emit(SeuilsLoaded(seuils: seuils, patientId: event.patientId));
    } catch (e) {
      emit(DashboardMedecinError(_msg(e)));
    }
  }

  Future<void> _onSaveSeuils(
    SaveSeuils event,
    Emitter<DashboardMedecinState> emit,
  ) async {
    emit(DashboardMedecinLoading());
    try {
      await repository.saveSeuils(
        event.patientId,
        event.seuils.cast<SeuilVital>(),
      );
      emit(const DashboardMedecinSuccess('Seuils enregistrés avec succès.'));
    } catch (e) {
      emit(DashboardMedecinError(_msg(e)));
    }
  }

  // ── Utilitaires ─────────────────────────────────────────────────────────────

  String _msg(Object e) => e.toString().replaceFirst('Exception: ', '');

  String _actionLabel(String action) {
    switch (action) {
      case 'acquitter':
        return 'acquittée';
      case 'resoudre':
        return 'résolue';
      case 'faux_positif':
        return 'marquée faux positif';
      default:
        return 'traitée';
    }
  }
}
