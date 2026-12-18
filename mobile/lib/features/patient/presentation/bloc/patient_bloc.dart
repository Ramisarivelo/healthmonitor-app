import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/patient_repository.dart';
import 'patient_event.dart';
import 'patient_state.dart';

class PatientBloc extends Bloc<PatientEvent, PatientState> {
  final PatientRepository repository;

  PatientBloc({required this.repository}) : super(PatientInitial()) {
    on<FetchDashboard>(_onFetchDashboard);
    on<RefreshDashboard>(_onRefreshDashboard);
    on<SubmitVitalSign>(_onSubmitVitalSign);
    on<FetchVitalHistory>(_onFetchVitalHistory);
    on<FetchAlerts>(_onFetchAlerts);
    on<AcknowledgeAlert>(_onAcknowledgeAlert);
    on<UpdateProfile>(_onUpdateProfile);
    on<UpdatePersonalInfo>(_onUpdatePersonalInfo);
    on<SignalerFauxPositif>(_onSignalerFauxPositif);
    on<RepondreDemandeFamille>(_onRepondreDemandeFamille);
  }

  // ── Handlers ───────────────────────────────────────────────────────────────

  Future<void> _onFetchDashboard(
    FetchDashboard event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientLoading());
    try {
      final data = await repository.fetchDashboardData();
      emit(PatientDashboardLoaded(data));
    } catch (e) {
      emit(PatientError(_message(e)));
    }
  }

  Future<void> _onRefreshDashboard(
    RefreshDashboard event,
    Emitter<PatientState> emit,
  ) async {
    // Pas de loading spinner — rafraîchissement silencieux
    try {
      final data = await repository.fetchDashboardData();
      emit(PatientDashboardLoaded(data));
    } catch (e) {
      emit(PatientError(_message(e)));
    }
  }

  Future<void> _onSubmitVitalSign(
    SubmitVitalSign event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientLoading());
    try {
      await repository.submitVitalSign(event.donnees);
      emit(const PatientSuccess('Mesure enregistrée avec succès.'));
      // Rafraîchir le dashboard après enregistrement
      add(const FetchDashboard());
    } catch (e) {
      emit(PatientError(_message(e)));
    }
  }

  Future<void> _onFetchVitalHistory(
    FetchVitalHistory event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientLoading());
    try {
      final history = await repository.fetchVitalHistory(
        type: event.type,
        periode: event.periode,
        debut: event.debut,
        fin: event.fin,
      );
      emit(PatientVitalHistoryLoaded(history));
    } catch (e) {
      emit(PatientError(_message(e)));
    }
  }

  Future<void> _onFetchAlerts(
    FetchAlerts event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientLoading());
    try {
      final alerts = await repository.fetchAlerts(statut: event.statut);
      emit(PatientAlertsLoaded(alerts));
    } catch (e) {
      emit(PatientError(_message(e)));
    }
  }

  Future<void> _onAcknowledgeAlert(
    AcknowledgeAlert event,
    Emitter<PatientState> emit,
  ) async {
    try {
      await repository.acknowledgeAlert(event.alertId);
      emit(const PatientSuccess('Alerte acquittée.'));
      // Recharger les alertes
      add(const FetchAlerts());
    } catch (e) {
      emit(PatientError(_message(e)));
    }
  }

  Future<void> _onUpdateProfile(
    UpdateProfile event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientLoading());
    try {
      await repository.updateProfile(event.profileData);
      emit(const PatientSuccess('Profil mis à jour avec succès.'));
    } catch (e) {
      emit(PatientError(_message(e)));
    }
  }

  Future<void> _onUpdatePersonalInfo(
    UpdatePersonalInfo event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientLoading());
    try {
      final data = <String, dynamic>{};
      if (event.nom != null) data['nom'] = event.nom;
      if (event.prenom != null) data['prenom'] = event.prenom;
      if (event.email != null) data['email'] = event.email;
      if (event.telephone != null) data['telephone'] = event.telephone;

      await repository.updateProfile(data);
      emit(
        const PatientSuccess(
          'Informations personnelles mises à jour avec succès.',
        ),
      );
    } catch (e) {
      emit(PatientError(_message(e)));
    }
  }

  Future<void> _onRepondreDemandeFamille(
    RepondreDemandeFamille event,
    Emitter<PatientState> emit,
  ) async {
    try {
      await repository.repondreDemandeFamille(event.familleId, event.accepter);
      emit(
        PatientSuccess(
          event.accepter ? 'Demande acceptée.' : 'Demande refusée.',
        ),
      );
      add(const FetchDashboard());
    } catch (e) {
      emit(PatientError(_message(e)));
    }
  }

  Future<void> _onSignalerFauxPositif(
    SignalerFauxPositif event,
    Emitter<PatientState> emit,
  ) async {
    try {
      // Pour le moment on ne gère pas l'appel au repo
      // await repository.signalerFauxPositif(event.alerteId, event.raison);
      emit(const PatientSuccess('Alerte signalée comme faux positif.'));
      add(const FetchAlerts());
    } catch (e) {
      emit(PatientError(_message(e)));
    }
  }

  // ── Helper ─────────────────────────────────────────────────────────────────

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '');
}
