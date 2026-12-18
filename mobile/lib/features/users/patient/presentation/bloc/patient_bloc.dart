import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/utils/api_service.dart';
import '../../data/repositories/patient_repository.dart';
import 'patient_event.dart';
import 'patient_state.dart';
import '../../data/models/patient_model.dart';

class PatientBloc extends Bloc<PatientEvent, PatientState> {
  final PatientRepository _repository;
  List<PatientModel> _currentPatients = [];

  PatientBloc({required PatientRepository repository})
    : _repository = repository,
      super(const PatientInitial()) {
    on<LoadPatients>(_onLoadPatients);
    on<SearchPatients>(_onSearchPatients);
    on<LoadPatientDetail>(_onLoadPatientDetail);
    on<CreatePatient>(_onCreatePatient);
    on<UpdatePatient>(_onUpdatePatient);
    on<DeletePatient>(_onDeletePatient);
    on<ToggleStatutPatient>(_onToggleStatut);
    on<AffecterPatientFamille>(_onAffecterPatient);
    on<ResetPatientStatus>(_onReset);
  }

  Future<void> _onLoadPatients(
    LoadPatients event,
    Emitter<PatientState> emit,
  ) async {
    emit(const PatientLoading());
    try {
      final patients = await _repository.getPatients(search: event.search);
      _currentPatients = patients;
      emit(PatientsLoaded(patients));
    } catch (e) {
      if (e is ApiException) {
        emit(PatientError(e.message));
      } else {
        emit(PatientError(e.toString()));
      }
    }
  }

  Future<void> _onSearchPatients(
    SearchPatients event,
    Emitter<PatientState> emit,
  ) async {
    emit(const PatientLoading());
    try {
      final patients = await _repository.getPatients(
        search: event.query.isEmpty ? null : event.query,
      );
      _currentPatients = patients;
      emit(PatientsLoaded(patients));
    } catch (e) {
      if (e is ApiException) {
        emit(PatientError(e.message));
      } else {
        emit(PatientError(e.toString()));
      }
    }
  }

  Future<void> _onLoadPatientDetail(
    LoadPatientDetail event,
    Emitter<PatientState> emit,
  ) async {
    emit(const PatientLoading());
    try {
      final patient = await _repository.getPatient(event.id);
      emit(PatientDetailLoaded(patient));
    } catch (e) {
      if (e is ApiException) {
        emit(PatientError(e.message));
      } else {
        emit(PatientError(e.toString()));
      }
    }
  }

  Future<void> _onCreatePatient(
    CreatePatient event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientActionLoading(_currentPatients));
    try {
      final patient = await _repository.createPatient(event.request);
      _currentPatients = [..._currentPatients, patient];
      emit(PatientCreated(patient));
    } catch (e) {
      if (e is ApiException) {
        emit(PatientError(e.message));
      } else {
        emit(PatientError(e.toString()));
      }
    }
  }

  Future<void> _onUpdatePatient(
    UpdatePatient event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientActionLoading(_currentPatients));
    try {
      final updated = await _repository.updatePatient(event.id, event.request);
      _currentPatients = _currentPatients
          .map((p) => p.id == event.id ? updated : p)
          .toList();
      emit(PatientUpdated(updated));
    } catch (e) {
      if (e is ApiException) {
        emit(PatientError(e.message));
      } else {
        emit(PatientError(e.toString()));
      }
    }
  }

  Future<void> _onDeletePatient(
    DeletePatient event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientActionLoading(_currentPatients));
    try {
      await _repository.deletePatient(event.id);
      _currentPatients = _currentPatients
          .where((p) => p.id != event.id)
          .toList();
      emit(PatientDeleted(event.id));
    } catch (e) {
      if (e is ApiException) {
        emit(PatientError(e.message));
      } else {
        emit(PatientError(e.toString()));
      }
    }
  }

  Future<void> _onToggleStatut(
    ToggleStatutPatient event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientActionLoading(_currentPatients));
    try {
      final PatientModel updated;
      if (event.activer) {
        updated = await _repository.activerPatient(event.id);
      } else {
        updated = await _repository.desactiverPatient(event.id);
      }
      _currentPatients = _currentPatients
          .map((p) => p.id == event.id ? updated : p)
          .toList();
      emit(PatientStatutChanged(updated));
    } catch (e) {
      if (e is ApiException) {
        emit(PatientError(e.message));
      } else {
        emit(PatientError(e.toString()));
      }
    }
  }

  Future<void> _onAffecterPatient(
    AffecterPatientFamille event,
    Emitter<PatientState> emit,
  ) async {
    emit(PatientActionLoading(_currentPatients));
    try {
      await _repository.affecterPatientAFamille(
        event.idPatient,
        event.idFamille,
      );
      emit(const PatientAffecteSuccess());
    } catch (e) {
      if (e is ApiException) {
        emit(PatientError(e.message));
      } else {
        emit(PatientError(e.toString()));
      }
    }
  }

  void _onReset(ResetPatientStatus event, Emitter<PatientState> emit) {
    emit(PatientsLoaded(_currentPatients));
  }
}
