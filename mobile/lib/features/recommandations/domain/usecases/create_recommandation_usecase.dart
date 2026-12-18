import '../../data/models/recommandation_model.dart';
import '../repositories/i_recommandation_repository.dart';

class CreateRecommandationUsecase {
  final IRecommandationRepository repository;

  const CreateRecommandationUsecase(this.repository);

  Future<RecommandationModel> call({
    required String patientId,
    required String titre,
    required String description,
    String? type,
    String? priorite,
    DateTime? dateRecommandation,
    DateTime? dateEcheance,
    String? notes,
  }) {
    return repository.create(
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
}
