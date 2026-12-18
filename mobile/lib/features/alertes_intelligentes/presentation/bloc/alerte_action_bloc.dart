import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/alerte_repository.dart';
import 'alerte_action_event.dart';
import 'alerte_action_state.dart';

class AlerteActionBloc extends Bloc<AlerteActionEvent, AlerteActionState> {
  final AlertesRepository repository;

  AlerteActionBloc({required this.repository}) : super(AlerteActionInitial()) {
    on<AcquitterAlerteEvent>(_onAcquitterAlerte);
    on<ResoudreAlerteEvent>(_onResoudreAlerte);
    on<SignalerFauxPositifEvent>(_onSignalerFauxPositif);
  }

  Future<void> _onAcquitterAlerte(
    AcquitterAlerteEvent event,
    Emitter<AlerteActionState> emit,
  ) async {
    emit(AlerteActionLoading());
    try {
      await repository.acquitterAlerte(event.alerteId);
      emit(const AlerteActionSuccess('Alerte acquittée avec succès.'));
    } catch (e) {
      emit(AlerteActionError(e.toString()));
    }
  }

  Future<void> _onResoudreAlerte(
    ResoudreAlerteEvent event,
    Emitter<AlerteActionState> emit,
  ) async {
    emit(AlerteActionLoading());
    try {
      await repository.resoudreAlerte(event.alerteId, event.note);
      emit(const AlerteActionSuccess('Alerte résolue avec succès.'));
    } catch (e) {
      emit(AlerteActionError(e.toString()));
    }
  }

  Future<void> _onSignalerFauxPositif(
    SignalerFauxPositifEvent event,
    Emitter<AlerteActionState> emit,
  ) async {
    emit(AlerteActionLoading());
    try {
      await repository.signalerFauxPositif(event.alerteId, event.raison);
      emit(const AlerteActionSuccess('Alerte signalée comme faux positif.'));
    } catch (e) {
      emit(AlerteActionError(e.toString()));
    }
  }
}
