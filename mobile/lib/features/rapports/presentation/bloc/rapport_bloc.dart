// mobile_flutter/lib/features/rapports/presentation/bloc/rapport_bloc.dart
// ✅ CORRECTION : Le BLoC est bien aligné avec les méthodes du repository.

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/rapport_repository.dart';
import 'rapport_event.dart';
import 'rapport_state.dart';

class RapportBloc extends Bloc<RapportEvent, RapportState> {
  final RapportRepository repository;

  RapportBloc({required this.repository}) : super(RapportInitial()) {
    on<GetRapportMensuelEvent>(_onGetRapportMensuel);
    on<GetRapportPatientEvent>(_onGetRapportPatient);
    on<GetRapportGlobalEvent>(_onGetRapportGlobal);
    on<DownloadRapportPdfEvent>(_onDownloadRapportPdf);
    on<DownloadRapportExcelEvent>(_onDownloadRapportExcel);
  }

  // ── Handlers ──────────────────────────────────────────────────────────────────

  Future<void> _onGetRapportMensuel(
    GetRapportMensuelEvent event,
    Emitter<RapportState> emit,
  ) async {
    emit(RapportLoading());
    try {
      final rapport = await repository.getRapportMensuel(
        event.mois,
        event.annee,
      );
      emit(RapportMensuelLoaded(rapport));
    } catch (e) {
      emit(RapportError(_msg(e)));
    }
  }

  Future<void> _onGetRapportPatient(
    GetRapportPatientEvent event,
    Emitter<RapportState> emit,
  ) async {
    emit(RapportLoading());
    try {
      final rapport = await repository.getRapportPatient(
        event.patientId,
        event.mois,
        event.annee,
      );
      emit(RapportMensuelLoaded(rapport));
    } catch (e) {
      emit(RapportError(_msg(e)));
    }
  }

  Future<void> _onGetRapportGlobal(
    GetRapportGlobalEvent event,
    Emitter<RapportState> emit,
  ) async {
    emit(RapportLoading());
    try {
      final rapport = await repository.getRapportGlobal(
        mois: event.mois,
        annee: event.annee,
      );
      emit(RapportGlobalLoaded(rapport));
    } catch (e) {
      emit(RapportError(_msg(e)));
    }
  }

  Future<void> _onDownloadRapportPdf(
    DownloadRapportPdfEvent event,
    Emitter<RapportState> emit,
  ) async {
    emit(RapportLoading());
    try {
      final bytes = await repository.downloadRapportPdfBytes(
        event.patientId,
        event.mois,
        event.annee,
      );
      final fileName =
          'rapport_${event.patientId}_${event.annee}_${event.mois}.pdf';
      emit(RapportFileDownloaded(bytes, 'PDF', fileName));
    } catch (e) {
      emit(RapportError(_msg(e)));
    }
  }

  Future<void> _onDownloadRapportExcel(
    DownloadRapportExcelEvent event,
    Emitter<RapportState> emit,
  ) async {
    emit(RapportLoading());
    try {
      final bytes = await repository.downloadRapportExcelBytes(
        event.patientId,
        event.mois,
        event.annee,
      );
      final fileName =
          'rapport_${event.patientId}_${event.annee}_${event.mois}.xlsx';
      emit(RapportFileDownloaded(bytes, 'Excel', fileName));
    } catch (e) {
      emit(RapportError(_msg(e)));
    }
  }

  String _msg(Object e) => e.toString().replaceFirst('Exception: ', '').trim();
}
