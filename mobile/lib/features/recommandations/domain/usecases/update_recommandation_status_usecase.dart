import '../../data/models/recommandation_model.dart';
import '../repositories/i_recommandation_repository.dart';

enum RecommandationStatusAction { vue, accepter, refuser, realiser }

class UpdateRecommandationStatusUsecase {
  final IRecommandationRepository repository;

  const UpdateRecommandationStatusUsecase(this.repository);

  Future<RecommandationModel> call({
    required String id,
    required RecommandationStatusAction action,
    String? notes,
    String? motif,
  }) {
    switch (action) {
      case RecommandationStatusAction.vue:
        return repository.marquerVue(id);
      case RecommandationStatusAction.accepter:
        return repository.marquerAcceptee(id, notes: notes);
      case RecommandationStatusAction.refuser:
        return repository.marquerRefusee(id, motif: motif ?? 'Non précisé');
      case RecommandationStatusAction.realiser:
        return repository.marquerRealisee(id);
    }
  }
}
