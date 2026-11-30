import '../entities/swipe.dart';
import '../repositories/swipes_repository.dart';

class GetCandidateSwipesUseCase {
  const GetCandidateSwipesUseCase(this._repository);

  final SwipesRepository _repository;

  Future<List<SwipeRecord>> call(String userId) {
    return _repository.getCandidateSwipes(userId);
  }
}
