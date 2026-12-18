import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../users/medecin/data/repositories/medecin_repository.dart';
import '../../data/repositories/affectation_repository.dart';
import 'affectation_event.dart';
import 'affectation_state.dart';

class AffectationBloc extends Bloc<AffectationEvent, AffectationState> {
  final MedecinRepository _medecinRepo;
  final AffectationRepository _affectationRepo;

  AffectationBloc({
    MedecinRepository? medecinRepo,
    AffectationRepository? affectationRepo,
  }) : _medecinRepo = medecinRepo ?? MedecinRepository(),
       _affectationRepo = affectationRepo ?? AffectationRepository(),
       super(AffectationInitial()) {
    on<LoadMedecins>(_onLoadMedecins);
    on<RechercherMedecins>(_onRechercherMedecins);
    on<EnvoyerDemandeAffectation>(_onEnvoyerDemande);
    on<AnnulerDemandeAffectation>(_onAnnulerDemande);
    on<VerifierStatutDemande>(_onVerifierStatut);
  }

  // ── Charger médecins + relation courante ────────────────────────────────────

  Future<void> _onLoadMedecins(
    LoadMedecins event,
    Emitter<AffectationState> emit,
  ) async {
    emit(AffectationLoading());
    try {
      // Paralléliser les deux appels
      final results = await Future.wait([
        _medecinRepo.getMedecins(search: event.recherche),
        _affectationRepo.getMedecinActuel(),
      ]);

      final medecins = results[0] as List;
      final relation = results[1] as RelationMedecin?;

      emit(
        MedecinsLoaded(medecins: medecins.cast(), relationCourante: relation),
      );
    } catch (e) {
      emit(AffectationError(_msg(e)));
    }
  }

  // ── Recherche live ──────────────────────────────────────────────────────────

  Future<void> _onRechercherMedecins(
    RechercherMedecins event,
    Emitter<AffectationState> emit,
  ) async {
    emit(AffectationLoading());
    try {
      final medecins = await _medecinRepo.getMedecins(
        search: event.query.trim().isEmpty ? null : event.query,
      );
      // Conserver la relation courante depuis l'état précédent si disponible
      RelationMedecin? relation;
      if (state is MedecinsLoaded) {
        relation = (state as MedecinsLoaded).relationCourante;
      }
      emit(MedecinsLoaded(medecins: medecins, relationCourante: relation));
    } catch (e) {
      emit(AffectationError(_msg(e)));
    }
  }

  // ── Envoyer une demande ─────────────────────────────────────────────────────

  Future<void> _onEnvoyerDemande(
    EnvoyerDemandeAffectation event,
    Emitter<AffectationState> emit,
  ) async {
    emit(AffectationLoading());
    try {
      await _affectationRepo.envoyerDemande(event.medecinId);

      // Trouver le nom du médecin dans l'état précédent
      String nomMedecin = 'le médecin';
      if (state is MedecinsLoaded) {
        final found = (state as MedecinsLoaded).medecins
            .where((m) => m.id == event.medecinId)
            .firstOrNull;
        if (found != null) nomMedecin = 'Dr. ${found.nomComplet}';
      }

      emit(DemandeEnvoyee(medecinId: event.medecinId, medecinNom: nomMedecin));

      // Recharger la liste pour mettre à jour les statuts
      add(const LoadMedecins());
    } catch (e) {
      emit(AffectationError(_msg(e)));
    }
  }

  // ── Annuler une demande ─────────────────────────────────────────────────────

  Future<void> _onAnnulerDemande(
    AnnulerDemandeAffectation event,
    Emitter<AffectationState> emit,
  ) async {
    emit(AffectationLoading());
    try {
      await _affectationRepo.annulerDemande(event.medecinId);
      emit(const DemandeAnnulee());
      add(const LoadMedecins());
    } catch (e) {
      emit(AffectationError(_msg(e)));
    }
  }

  // ── Vérifier le statut ──────────────────────────────────────────────────────

  Future<void> _onVerifierStatut(
    VerifierStatutDemande event,
    Emitter<AffectationState> emit,
  ) async {
    try {
      final statut = await _affectationRepo.getStatutDemande(event.medecinId);
      emit(StatutDemandeCharge(medecinId: event.medecinId, statut: statut));
    } catch (e) {
      emit(AffectationError(_msg(e)));
    }
  }

  String _msg(Object e) => e.toString().replaceFirst('Exception: ', '');
}
