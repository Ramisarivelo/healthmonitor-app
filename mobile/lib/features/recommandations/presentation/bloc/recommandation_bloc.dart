import 'package:flutter_bloc/flutter_bloc.dart';
import 'recommandation_event.dart';
import 'recommandation_state.dart';
import '../../domain/repositories/i_recommandation_repository.dart';
import '../../domain/usecases/update_recommandation_status_usecase.dart';

class RecommandationBloc
    extends Bloc<RecommandationEvent, RecommandationState> {
  final IRecommandationRepository repository;
  final bool isMedecin;

  RecommandationBloc({required this.repository, this.isMedecin = false})
    : super(const RecommandationInitial()) {
    on<LoadRecommandations>(_onLoadRecommandations);
    on<LoadRecommandationDetail>(_onLoadDetail);
    on<LoadUrgentesNonVues>(_onLoadUrgentes);
    on<LoadCompteurActives>(_onLoadCompteur);
    on<CreateRecommandation>(_onCreate);
    on<UpdateRecommandation>(_onUpdate);
    on<DeleteRecommandation>(_onDelete);
    on<ChangeRecommandationStatus>(_onChangeStatus);
    on<ResetRecommandationStatus>(_onReset);
  }

  // ── Handlers ──────────────────────────────────────────────────────────────────

  Future<void> _onLoadRecommandations(
    LoadRecommandations event,
    Emitter<RecommandationState> emit,
  ) async {
    emit(const RecommandationLoading());
    try {
      final list = await (isMedecin
          ? repository.getRecommandationsMedecin(
              statut: event.statut,
              type: event.type,
              priorite: event.priorite,
              patientId: event.patientId,
              activesSeulement: event.activesSeulement,
              dateDebut: event.dateDebut,
              dateFin: event.dateFin,
            )
          : repository.getMesRecommandations(
              statut: event.statut,
              type: event.type,
              priorite: event.priorite,
              activesSeulement: event.activesSeulement,
              dateDebut: event.dateDebut,
              dateFin: event.dateFin,
            ));
      emit(RecommandationListLoaded(recommandations: list));
    } catch (e) {
      emit(RecommandationError(_msg(e)));
    }
  }

  Future<void> _onLoadDetail(
    LoadRecommandationDetail event,
    Emitter<RecommandationState> emit,
  ) async {
    emit(const RecommandationLoading());
    try {
      final detail = await repository.getDetail(event.id);
      emit(RecommandationDetailLoaded(detail));
    } catch (e) {
      emit(RecommandationError(_msg(e)));
    }
  }

  Future<void> _onLoadUrgentes(
    LoadUrgentesNonVues event,
    Emitter<RecommandationState> emit,
  ) async {
    emit(const RecommandationLoading());
    try {
      final urgentes = await repository.getUrgentesNonVues();
      emit(RecommandationUrgentesLoaded(urgentes));
    } catch (e) {
      emit(RecommandationError(_msg(e)));
    }
  }

  Future<void> _onLoadCompteur(
    LoadCompteurActives event,
    Emitter<RecommandationState> emit,
  ) async {
    try {
      final count = await repository.countActives();
      // On garde l'état précédent si c'était une liste chargée
      if (state is RecommandationListLoaded) {
        final current = state as RecommandationListLoaded;
        emit(
          RecommandationListLoaded(
            recommandations: current.recommandations,
            totalActives: count,
          ),
        );
      } else {
        emit(
          RecommandationListLoaded(
            recommandations: const [],
            totalActives: count,
          ),
        );
      }
    } catch (_) {
      // Ignorer les erreurs de compteur (non bloquant)
    }
  }

  Future<void> _onCreate(
    CreateRecommandation event,
    Emitter<RecommandationState> emit,
  ) async {
    emit(const RecommandationLoading());
    try {
      await repository.create(
        patientId: event.patientId,
        titre: event.titre,
        description: event.description,
        type: event.type,
        priorite: event.priorite,
        dateRecommandation: event.dateRecommandation,
        dateEcheance: event.dateEcheance,
        notes: event.notes,
      );
      emit(
        const RecommandationActionSuccess('Recommandation créée avec succès.'),
      );
      // Recharger la liste
      add(const LoadRecommandations());
    } catch (e) {
      emit(RecommandationError(_msg(e)));
    }
  }

  Future<void> _onUpdate(
    UpdateRecommandation event,
    Emitter<RecommandationState> emit,
  ) async {
    emit(const RecommandationLoading());
    try {
      final updated = await repository.update(
        id: event.id,
        titre: event.titre,
        description: event.description,
        type: event.type,
        priorite: event.priorite,
        dateRecommandation: event.dateRecommandation,
        dateEcheance: event.dateEcheance,
        notes: event.notes,
      );
      emit(
        const RecommandationActionSuccess(
          'Recommandation mise à jour avec succès.',
        ),
      );
      emit(RecommandationDetailLoaded(updated));
    } catch (e) {
      emit(RecommandationError(_msg(e)));
    }
  }

  Future<void> _onDelete(
    DeleteRecommandation event,
    Emitter<RecommandationState> emit,
  ) async {
    emit(const RecommandationLoading());
    try {
      await repository.delete(event.id);
      emit(const RecommandationActionSuccess('Recommandation supprimée.'));
      add(const LoadRecommandations());
    } catch (e) {
      emit(RecommandationError(_msg(e)));
    }
  }

  Future<void> _onChangeStatus(
    ChangeRecommandationStatus event,
    Emitter<RecommandationState> emit,
  ) async {
    emit(const RecommandationLoading());
    try {
      final usecase = UpdateRecommandationStatusUsecase(repository);
      final updated = await usecase(
        id: event.id,
        action: event.action,
        notes: event.notes,
        motif: event.motif,
      );
      final message = _statusMessage(event.action);
      emit(RecommandationActionSuccess(message));
      emit(RecommandationDetailLoaded(updated));
      // Recharger la liste en arrière-plan
      add(const LoadRecommandations());
    } catch (e) {
      emit(RecommandationError(_msg(e)));
    }
  }

  void _onReset(
    ResetRecommandationStatus event,
    Emitter<RecommandationState> emit,
  ) {
    // Retourne à l'état chargé si possible
    if (state is RecommandationDetailLoaded) {
      // Ne rien faire, on reste sur le détail
    } else {
      add(const LoadRecommandations());
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  String _msg(Object e) => e.toString().replaceFirst('Exception: ', '').trim();

  String _statusMessage(RecommandationStatusAction action) {
    switch (action) {
      case RecommandationStatusAction.vue:
        return 'Recommandation marquée comme vue.';
      case RecommandationStatusAction.accepter:
        return 'Recommandation acceptée.';
      case RecommandationStatusAction.refuser:
        return 'Recommandation refusée.';
      case RecommandationStatusAction.realiser:
        return 'Recommandation marquée comme réalisée.';
    }
  }
}
