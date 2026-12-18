import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/utils/api_service.dart';
import '../../data/repositories/medecin_repository.dart';
import 'medecin_event.dart';
import 'medecin_state.dart';
import '../../data/models/medecin_model.dart';

class MedecinBloc extends Bloc<MedecinEvent, MedecinState> {
  final MedecinRepository _repository;
  List<MedecinModel> _currentMedecins = [];

  MedecinBloc({required MedecinRepository repository})
    : _repository = repository,
      super(const MedecinInitial()) {
    on<LoadMedecins>(_onLoadMedecins);
    on<SearchMedecins>(_onSearchMedecins);
    on<LoadMedecinDetail>(_onLoadMedecinDetail);
    on<CreateMedecin>(_onCreateMedecin);
    on<UpdateMedecin>(_onUpdateMedecin);
    on<DeleteMedecin>(_onDeleteMedecin);
    on<ToggleStatutMedecin>(_onToggleStatut);
    on<ResetMedecinStatus>(_onReset);
  }

  Future<void> _onLoadMedecins(
    LoadMedecins event,
    Emitter<MedecinState> emit,
  ) async {
    emit(const MedecinLoading());
    try {
      final medecins = await _repository.getMedecins(search: event.search);
      _currentMedecins = medecins;
      emit(MedecinsLoaded(medecins));
    } catch (e) {
      if (e is ApiException) {
        emit(MedecinError(e.message));
      } else {
        emit(MedecinError(e.toString()));
      }
    }
  }

  Future<void> _onSearchMedecins(
    SearchMedecins event,
    Emitter<MedecinState> emit,
  ) async {
    emit(const MedecinLoading());
    try {
      final medecins = await _repository.getMedecins(
        search: event.query.isEmpty ? null : event.query,
      );
      _currentMedecins = medecins;
      emit(MedecinsLoaded(medecins));
    } catch (e) {
      if (e is ApiException) {
        emit(MedecinError(e.message));
      } else {
        emit(MedecinError(e.toString()));
      }
    }
  }

  Future<void> _onLoadMedecinDetail(
    LoadMedecinDetail event,
    Emitter<MedecinState> emit,
  ) async {
    emit(const MedecinLoading());
    try {
      final medecin = await _repository.getMedecin(event.id);
      emit(MedecinDetailLoaded(medecin));
    } catch (e) {
      if (e is ApiException) {
        emit(MedecinError(e.message));
      } else {
        emit(MedecinError(e.toString()));
      }
    }
  }

  Future<void> _onCreateMedecin(
    CreateMedecin event,
    Emitter<MedecinState> emit,
  ) async {
    emit(MedecinActionLoading(_currentMedecins));
    try {
      final medecin = await _repository.createMedecin(event.request);
      _currentMedecins = [..._currentMedecins, medecin];
      emit(MedecinCreated(medecin));
    } catch (e) {
      if (e is ApiException) {
        emit(MedecinError(e.message));
      } else {
        emit(MedecinError(e.toString()));
      }
    }
  }

  Future<void> _onUpdateMedecin(
    UpdateMedecin event,
    Emitter<MedecinState> emit,
  ) async {
    emit(MedecinActionLoading(_currentMedecins));
    try {
      final updated = await _repository.updateMedecin(event.id, event.request);
      _currentMedecins = _currentMedecins
          .map((m) => m.id == event.id ? updated : m)
          .toList();
      emit(MedecinUpdated(updated));
    } catch (e) {
      if (e is ApiException) {
        emit(MedecinError(e.message));
      } else {
        emit(MedecinError(e.toString()));
      }
    }
  }

  Future<void> _onDeleteMedecin(
    DeleteMedecin event,
    Emitter<MedecinState> emit,
  ) async {
    emit(MedecinActionLoading(_currentMedecins));
    try {
      await _repository.deleteMedecin(event.id);
      _currentMedecins = _currentMedecins
          .where((m) => m.id != event.id)
          .toList();
      emit(MedecinDeleted(event.id));
    } catch (e) {
      if (e is ApiException) {
        emit(MedecinError(e.message));
      } else {
        emit(MedecinError(e.toString()));
      }
    }
  }

  Future<void> _onToggleStatut(
    ToggleStatutMedecin event,
    Emitter<MedecinState> emit,
  ) async {
    emit(MedecinActionLoading(_currentMedecins));
    try {
      final MedecinModel updated;
      if (event.activer) {
        updated = await _repository.activerMedecin(event.id);
      } else {
        updated = await _repository.desactiverMedecin(event.id);
      }
      _currentMedecins = _currentMedecins
          .map((m) => m.id == event.id ? updated : m)
          .toList();
      emit(MedecinStatutChanged(updated));
    } catch (e) {
      if (e is ApiException) {
        emit(MedecinError(e.message));
      } else {
        emit(MedecinError(e.toString()));
      }
    }
  }

  void _onReset(ResetMedecinStatus event, Emitter<MedecinState> emit) {
    emit(MedecinsLoaded(_currentMedecins));
  }
}
