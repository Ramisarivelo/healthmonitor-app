import '../../data/models/recommandation_model.dart';
import '../repositories/i_recommandation_repository.dart';

class GetRecommandationsUsecase {
  final IRecommandationRepository repository;
  final bool isMedecin;

  const GetRecommandationsUsecase({
    required this.repository,
    this.isMedecin = false,
  });

  Future<List<RecommandationModel>> call({
    String? statut,
    String? type,
    String? priorite,
    String? patientId,
    bool? activesSeulement,
    String? dateDebut,
    String? dateFin,
  }) {
    if (isMedecin) {
      return repository.getRecommandationsMedecin(
        statut: statut,
        type: type,
        priorite: priorite,
        patientId: patientId,
        activesSeulement: activesSeulement,
        dateDebut: dateDebut,
        dateFin: dateFin,
      );
    }
    return repository.getMesRecommandations(
      statut: statut,
      type: type,
      priorite: priorite,
      activesSeulement: activesSeulement,
      dateDebut: dateDebut,
      dateFin: dateFin,
    );
  }
}
