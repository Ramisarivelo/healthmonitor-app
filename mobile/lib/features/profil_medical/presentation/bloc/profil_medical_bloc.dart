import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/profil_medical_repository.dart';
import 'profil_medical_event.dart';
import 'profil_medical_state.dart';

class ProfilMedicalBloc extends Bloc<ProfilMedicalEvent, ProfilMedicalState> {
  final ProfilMedicalRepository repository;

  ProfilMedicalBloc({required this.repository})
    : super(ProfilMedicalInitial()) {
    on<LoadProfilMedical>(_onLoad);
    on<SaveProfilMedical>(_onSave);
    on<DeleteProfilMedical>(_onDelete);
    on<AddAllergie>(_onAddAllergie);
    on<UpdateAllergie>(_onUpdateAllergie);
    on<DeleteAllergie>(_onDeleteAllergie);
    on<AddMaladie>(_onAddMaladie);
    on<UpdateMaladie>(_onUpdateMaladie);
    on<DeleteMaladie>(_onDeleteMaladie);
    on<AddMedicament>(_onAddMedicament);
    on<UpdateMedicament>(_onUpdateMedicament);
    on<DeleteMedicament>(_onDeleteMedicament);
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  String? get _utilisateurId {
    final s = state;
    if (s is ProfilMedicalLoaded) return s.profilMedical.utilisateurId;
    if (s is ProfilMedicalSaved) return s.profilMedical.utilisateurId;
    return null;
  }

  /// Recharge le profil complet depuis l'API après toute mutation
  Future<void> _reload(
    String utilisateurId,
    Emitter<ProfilMedicalState> emit,
  ) async {
    try {
      final profil = await repository.getProfilMedical(utilisateurId);
      emit(ProfilMedicalLoaded(profil));
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  String _msg(Object e) => e.toString().replaceFirst('Exception: ', '');

  // ── Profil ──────────────────────────────────────────────────────────────────

  Future<void> _onLoad(
    LoadProfilMedical event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalLoading());
    try {
      final profil = await repository.getProfilMedical(event.utilisateurId);
      emit(ProfilMedicalLoaded(profil));
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('404') || msg.toLowerCase().contains('introuvable')) {
        emit(ProfilMedicalEmpty(event.utilisateurId));
      } else {
        emit(ProfilMedicalError(_msg(e)));
      }
    }
  }

  Future<void> _onSave(
    SaveProfilMedical event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalLoading());
    try {
      final saved = event.profilMedical.id == null
          ? await repository.createProfilMedical(
              event.utilisateurId,
              event.profilMedical,
            )
          : await repository.updateProfilMedical(
              event.utilisateurId,
              event.profilMedical,
            );
      emit(ProfilMedicalSaved(saved));
      // Recharger avec les relations complètes
      await _reload(event.utilisateurId, emit);
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  Future<void> _onDelete(
    DeleteProfilMedical event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalLoading());
    try {
      await repository.deleteProfilMedical(event.utilisateurId);
      emit(ProfilMedicalDeleted());
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  // ── Allergies ───────────────────────────────────────────────────────────────

  Future<void> _onAddAllergie(
    AddAllergie event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalSubLoading());
    try {
      await repository.addAllergie(event.profilId, event.allergie);
      emit(const ProfilMedicalRelationSuccess('Allergie ajoutée avec succès.'));
      if (_utilisateurId != null) await _reload(_utilisateurId!, emit);
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  Future<void> _onUpdateAllergie(
    UpdateAllergie event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalSubLoading());
    try {
      await repository.updateAllergie(event.profilId, event.allergie);
      emit(const ProfilMedicalRelationSuccess('Allergie mise à jour.'));
      if (_utilisateurId != null) await _reload(_utilisateurId!, emit);
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  Future<void> _onDeleteAllergie(
    DeleteAllergie event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalSubLoading());
    try {
      await repository.deleteAllergie(event.profilId, event.allergieId);
      emit(const ProfilMedicalRelationSuccess('Allergie supprimée.'));
      if (_utilisateurId != null) await _reload(_utilisateurId!, emit);
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  // ── Maladies ─────────────────────────────────────────────────────────────────

  Future<void> _onAddMaladie(
    AddMaladie event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalSubLoading());
    try {
      await repository.addMaladie(event.profilId, event.maladie);
      emit(const ProfilMedicalRelationSuccess('Maladie ajoutée avec succès.'));
      if (_utilisateurId != null) await _reload(_utilisateurId!, emit);
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  Future<void> _onUpdateMaladie(
    UpdateMaladie event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalSubLoading());
    try {
      await repository.updateMaladie(event.profilId, event.maladie);
      emit(const ProfilMedicalRelationSuccess('Maladie mise à jour.'));
      if (_utilisateurId != null) await _reload(_utilisateurId!, emit);
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  Future<void> _onDeleteMaladie(
    DeleteMaladie event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalSubLoading());
    try {
      await repository.deleteMaladie(event.profilId, event.maladieId);
      emit(const ProfilMedicalRelationSuccess('Maladie supprimée.'));
      if (_utilisateurId != null) await _reload(_utilisateurId!, emit);
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  // ── Médicaments ──────────────────────────────────────────────────────────────

  Future<void> _onAddMedicament(
    AddMedicament event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalSubLoading());
    try {
      await repository.addMedicament(event.profilId, event.medicament);
      emit(
        const ProfilMedicalRelationSuccess('Médicament ajouté avec succès.'),
      );
      if (_utilisateurId != null) await _reload(_utilisateurId!, emit);
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  Future<void> _onUpdateMedicament(
    UpdateMedicament event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalSubLoading());
    try {
      await repository.updateMedicament(event.profilId, event.medicament);
      emit(const ProfilMedicalRelationSuccess('Médicament mis à jour.'));
      if (_utilisateurId != null) await _reload(_utilisateurId!, emit);
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }

  Future<void> _onDeleteMedicament(
    DeleteMedicament event,
    Emitter<ProfilMedicalState> emit,
  ) async {
    emit(ProfilMedicalSubLoading());
    try {
      await repository.deleteMedicament(event.profilId, event.medicamentId);
      emit(const ProfilMedicalRelationSuccess('Médicament supprimé.'));
      if (_utilisateurId != null) await _reload(_utilisateurId!, emit);
    } catch (e) {
      emit(ProfilMedicalError(_msg(e)));
    }
  }
}
