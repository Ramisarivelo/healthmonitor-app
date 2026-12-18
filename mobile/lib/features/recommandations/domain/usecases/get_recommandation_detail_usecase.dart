import '../../data/models/recommandation_model.dart';
import '../repositories/i_recommandation_repository.dart';

class GetRecommandationDetailUsecase {
  final IRecommandationRepository repository;

  const GetRecommandationDetailUsecase(this.repository);

  Future<RecommandationModel> call(String id) {
    return repository.getDetail(id);
  }
}
