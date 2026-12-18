import '../datasources/recommandation_remote_data_source.dart';
import '../../domain/repositories/i_recommandation_repository.dart';
import '../models/recommandation_model.dart';

class RecommandationRepositoryImpl implements IRecommandationRepository {
  final RecommandationRemoteDataSource dataSource;

  const RecommandationRepositoryImpl({required this.dataSource});

  @override
  Future<List<RecommandationModel>> getMesRecommandations({
    String? statut,
    String? type,
    String? priorite,
    bool? activesSeulement,
    String? dateDebut,
    String? dateFin,
  }) {
    return dataSource.getMesRecommandations(
      statut: statut,
      type: type,
      priorite: priorite,
      activesSeulement: activesSeulement,
      dateDebut: dateDebut,
      dateFin: dateFin,
    );
  }

  @override
  Future<List<RecommandationModel>> getRecommandationsMedecin({
    String? statut,
    String? type,
    String? priorite,
    String? patientId,
    bool? activesSeulement,
    String? dateDebut,
    String? dateFin,
  }) {
    return dataSource.getRecommandationsMedecin(
      statut: statut,
      type: type,
      priorite: priorite,
      patientId: patientId,
      activesSeulement: activesSeulement,
      dateDebut: dateDebut,
      dateFin: dateFin,
    );
  }

  @override
  Future<List<RecommandationModel>> getUrgentesNonVues() {
    return dataSource.getUrgentesNonVues();
  }

  @override
  Future<int> countActives() {
    return dataSource.countActives();
  }

  @override
  Future<RecommandationModel> getDetail(String id) {
    return dataSource.getDetail(id);
  }

  @override
  Future<RecommandationModel> create({
    required String patientId,
    required String titre,
    required String description,
    String? type,
    String? priorite,
    DateTime? dateRecommandation,
    DateTime? dateEcheance,
    String? notes,
  }) {
    return dataSource.create(
      patientId: patientId,
      titre: titre,
      description: description,
      type: type,
      priorite: priorite,
      dateRecommandation: dateRecommandation,
      dateEcheance: dateEcheance,
      notes: notes,
    );
  }

  @override
  Future<RecommandationModel> update({
    required String id,
    String? titre,
    String? description,
    String? type,
    String? priorite,
    DateTime? dateRecommandation,
    DateTime? dateEcheance,
    String? notes,
  }) {
    return dataSource.update(
      id: id,
      titre: titre,
      description: description,
      type: type,
      priorite: priorite,
      dateRecommandation: dateRecommandation,
      dateEcheance: dateEcheance,
      notes: notes,
    );
  }

  @override
  Future<RecommandationModel> marquerVue(String id) {
    return dataSource.marquerVue(id);
  }

  @override
  Future<RecommandationModel> marquerAcceptee(String id, {String? notes}) {
    return dataSource.marquerAcceptee(id, notes: notes);
  }

  @override
  Future<RecommandationModel> marquerRefusee(
    String id, {
    required String motif,
  }) {
    return dataSource.marquerRefusee(id, motif: motif);
  }

  @override
  Future<RecommandationModel> marquerRealisee(String id) {
    return dataSource.marquerRealisee(id);
  }

  @override
  Future<void> delete(String id) {
    return dataSource.delete(id);
  }
}
