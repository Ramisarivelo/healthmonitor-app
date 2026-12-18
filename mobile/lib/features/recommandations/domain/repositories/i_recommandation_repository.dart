import '../../data/models/recommandation_model.dart';

abstract class IRecommandationRepository {
  // ── Liste (patient connecté) ──────────────────────────────────────────────
  Future<List<RecommandationModel>> getMesRecommandations({
    String? statut,
    String? type,
    String? priorite,
    bool? activesSeulement,
    String? dateDebut,
    String? dateFin,
  });

  // ── Liste (médecin connecté → ses patients) ─────────────────────────────
  Future<List<RecommandationModel>> getRecommandationsMedecin({
    String? statut,
    String? type,
    String? priorite,
    String? patientId,
    bool? activesSeulement,
    String? dateDebut,
    String? dateFin,
  });

  // ── Urgentes non vues (patient) ──────────────────────────────────────────
  Future<List<RecommandationModel>> getUrgentesNonVues();

  // ── Compteur actives (patient) ──────────────────────────────────────────
  Future<int> countActives();

  // ── Détail ─────────────────────────────────────────────────────────────────
  Future<RecommandationModel> getDetail(String id);

  // ── Création (médecin) ────────────────────────────────────────────────────
  Future<RecommandationModel> create({
    required String patientId,
    required String titre,
    required String description,
    String? type,
    String? priorite,
    DateTime? dateRecommandation,
    DateTime? dateEcheance,
    String? notes,
  });

  // ── Mise à jour (médecin) ─────────────────────────────────────────────────
  Future<RecommandationModel> update({
    required String id,
    String? titre,
    String? description,
    String? type,
    String? priorite,
    DateTime? dateRecommandation,
    DateTime? dateEcheance,
    String? notes,
  });

  // ── Changement de statut ──────────────────────────────────────────────────
  Future<RecommandationModel> marquerVue(String id);
  Future<RecommandationModel> marquerAcceptee(String id, {String? notes});
  Future<RecommandationModel> marquerRefusee(
    String id, {
    required String motif,
  });
  Future<RecommandationModel> marquerRealisee(String id);

  // ── Suppression (médecin) ─────────────────────────────────────────────────
  Future<void> delete(String id);
}
