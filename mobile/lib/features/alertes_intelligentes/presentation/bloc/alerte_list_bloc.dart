import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/alerte_repository.dart';
import 'alerte_list_event.dart';
import 'alerte_list_state.dart';

class AlerteListBloc extends Bloc<AlerteListEvent, AlerteListState> {
  final AlertesRepository repository;

  bool? _lastEstActive;
  String? _lastNiveau;

  AlerteListBloc({required this.repository}) : super(AlerteListInitial()) {
    on<LoadAlertes>(_onLoadAlertes);
    on<FilterAlertes>(_onFilterAlertes);
    on<RefreshAlertes>(_onRefreshAlertes);
  }

  Future<void> _onLoadAlertes(
    LoadAlertes event,
    Emitter<AlerteListState> emit,
  ) async {
    emit(AlerteListLoading());
    try {
      _lastEstActive = event.estActive;
      _lastNiveau = event.niveau;
      final alertes = await repository.getAlertes(
        estActive: event.estActive,
        niveau: event.niveau,
      );
      emit(AlerteListLoaded(alertes));
    } catch (e) {
      emit(AlerteListError(e.toString()));
    }
  }

  Future<void> _onFilterAlertes(
    FilterAlertes event,
    Emitter<AlerteListState> emit,
  ) async {
    emit(AlerteListLoading());
    try {
      _lastEstActive = event.estActive;
      _lastNiveau = event.niveau;
      final alertes = await repository.getAlertes(
        estActive: event.estActive,
        niveau: event.niveau,
      );
      emit(AlerteListLoaded(alertes));
    } catch (e) {
      emit(AlerteListError(e.toString()));
    }
  }

  Future<void> _onRefreshAlertes(
    RefreshAlertes event,
    Emitter<AlerteListState> emit,
  ) async {
    try {
      final alertes = await repository.getAlertes(
        estActive: _lastEstActive,
        niveau: _lastNiveau,
      );
      emit(AlerteListLoaded(alertes));
    } catch (e) {
      emit(AlerteListError(e.toString()));
    }
  }
}
