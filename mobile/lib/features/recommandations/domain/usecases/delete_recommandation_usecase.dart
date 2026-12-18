import '../repositories/i_recommandation_repository.dart';

class DeleteRecommandationUsecase {
  final IRecommandationRepository repository;

  const DeleteRecommandationUsecase(this.repository);

  Future<void> call(String id) {
    return repository.delete(id);
  }
}
