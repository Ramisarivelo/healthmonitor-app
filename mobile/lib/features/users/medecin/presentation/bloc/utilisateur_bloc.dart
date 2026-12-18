// ============================================================
// utilisateur_bloc.dart — BLoC gestion utilisateurs
// ============================================================

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/utilisateur_repository.dart';
import '../../data/models/utilisateur_model.dart';
import 'utilisateur_event.dart';
import 'utilisateur_state.dart';

class UtilisateurBloc extends Bloc<UtilisateurEvent, UtilisateurState> {
  final UtilisateurRepository _repo;
  List<UtilisateurModel> _courants = [];

  UtilisateurBloc({required UtilisateurRepository repository})
    : _repo = repository,
      super(const UtilisateurInitial()) {
    on<ChargerUtilisateurs>(_onCharger);
    on<ChargerPatients>(_onChargerPatients);
    on<ChargerMedecins>(_onChargerMedecins);
    on<ChargerFamille>(_onChargerFamille);
    on<ChargerDetailUtilisateur>(_onChargerDetail);
    on<RechercherUtilisateurs>(_onRechercher);
    on<CreerUtilisateur>(_onCreer);
    on<MettreAJourUtilisateur>(_onMettreAJour);
    on<SupprimerUtilisateur>(_onSupprimer);
    on<ActiverCompte>(_onActiver);
    on<DesactiverCompte>(_onDesactiver);
    on<AffecterMedecin>(_onAffecterMedecin);
    on<RetirerMedecin>(_onRetirerMedecin);
    on<AffecterFamille>(_onAffecterFamille);
    on<RetirerFamille>(_onRetirerFamille);
    on<ResetStatutUtilisateur>(_onReset);
  }

  // ── Chargement ───────────────────────────────────────────────────────────────

  Future<void> _onCharger(
    ChargerUtilisateurs e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(const UtilisateurChargement());
    try {
      _courants = await _repo.listerTous(e.filtres);
      emit(UtilisateursCharges(_courants));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onChargerPatients(
    ChargerPatients e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(const UtilisateurChargement());
    try {
      _courants = await _repo.listerPatients();
      emit(UtilisateursCharges(_courants));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onChargerMedecins(
    ChargerMedecins e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(const UtilisateurChargement());
    try {
      _courants = await _repo.listerMedecins();
      emit(UtilisateursCharges(_courants));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onChargerFamille(
    ChargerFamille e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(const UtilisateurChargement());
    try {
      _courants = await _repo.listerFamille();
      emit(UtilisateursCharges(_courants));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onChargerDetail(
    ChargerDetailUtilisateur e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(const UtilisateurChargement());
    try {
      final u = await _repo.getUtilisateur(e.id);
      emit(UtilisateurDetailCharge(u));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onRechercher(
    RechercherUtilisateurs e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(const UtilisateurChargement());
    try {
      _courants = await _repo.listerTous(
        FiltresUtilisateurs(role: e.role, recherche: e.query),
      );
      emit(UtilisateursCharges(_courants));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  // ── CRUD ─────────────────────────────────────────────────────────────────────

  Future<void> _onCreer(
    CreerUtilisateur e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(UtilisateurActionEnCours(_courants));
    try {
      final u = await _repo.creer(e.request);
      _courants = [..._courants, u];
      emit(UtilisateurCree(u));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onMettreAJour(
    MettreAJourUtilisateur e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(UtilisateurActionEnCours(_courants));
    try {
      final u = await _repo.mettreAJour(e.id, e.request);
      _courants = _courants.map((x) => x.id == e.id ? u : x).toList();
      emit(UtilisateurMisAJour(u));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onSupprimer(
    SupprimerUtilisateur e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(UtilisateurActionEnCours(_courants));
    try {
      await _repo.supprimer(e.id);
      _courants = _courants.where((x) => x.id != e.id).toList();
      emit(UtilisateurSupprime(e.id));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  // ── Activation ───────────────────────────────────────────────────────────────

  Future<void> _onActiver(
    ActiverCompte e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(UtilisateurActionEnCours(_courants));
    try {
      final u = await _repo.activer(e.id);
      _courants = _courants.map((x) => x.id == e.id ? u : x).toList();
      emit(CompteActive(u));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onDesactiver(
    DesactiverCompte e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(UtilisateurActionEnCours(_courants));
    try {
      final u = await _repo.desactiver(e.id);
      _courants = _courants.map((x) => x.id == e.id ? u : x).toList();
      emit(CompteDesactive(u));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  // ── Affectations ─────────────────────────────────────────────────────────────

  Future<void> _onAffecterMedecin(
    AffecterMedecin e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(UtilisateurActionEnCours(_courants));
    try {
      await _repo.affecterMedecin(
        e.patientId,
        AffectationMedecinRequest(medecinId: e.medecinId),
      );
      emit(const AffectationReussie('Médecin affecté au patient avec succès.'));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onRetirerMedecin(
    RetirerMedecin e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(UtilisateurActionEnCours(_courants));
    try {
      await _repo.retirerMedecin(e.patientId, e.medecinId);
      emit(const RetraitAffectationReussi('Médecin retiré du patient.'));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onAffecterFamille(
    AffecterFamille e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(UtilisateurActionEnCours(_courants));
    try {
      await _repo.affecterFamille(
        e.patientId,
        AffectationFamilleRequest(
          familleId: e.familleId,
          lienParente: e.lienParente,
        ),
      );
      emit(const AffectationReussie('Proche affecté au patient avec succès.'));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  Future<void> _onRetirerFamille(
    RetirerFamille e,
    Emitter<UtilisateurState> emit,
  ) async {
    emit(UtilisateurActionEnCours(_courants));
    try {
      await _repo.retirerFamille(e.patientId, e.familleId);
      emit(const RetraitAffectationReussi('Proche retiré du patient.'));
    } catch (err) {
      emit(UtilisateurErreur(err.toString()));
    }
  }

  void _onReset(ResetStatutUtilisateur e, Emitter<UtilisateurState> emit) {
    emit(UtilisateursCharges(_courants));
  }
}
