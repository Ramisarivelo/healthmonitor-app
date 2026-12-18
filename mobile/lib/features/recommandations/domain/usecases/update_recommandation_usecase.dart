import '../../data/models/recommandation_model.dart';
import '../repositories/i_recommandation_repository.dart';

class UpdateRecommandationUsecase {
  final IRecommandationRepository repository;

  const UpdateRecommandationUsecase(this.repository);

  Future<RecommandationModel> call({
    required String id,
    String? titre,
    String? description,
    String? type,
    String? priorite,
    DateTime? dateRecommandation,
    DateTime? dateEcheance,
    String? notes,
  }) {
    return repository.update(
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
}
