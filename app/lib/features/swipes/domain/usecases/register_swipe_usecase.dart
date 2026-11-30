import '../entities/swipe.dart';
import '../repositories/swipes_repository.dart';

class RegisterSwipeUseCase {
  const RegisterSwipeUseCase(this._repository);

  final SwipesRepository _repository;

  Future<SwipeRecord> call({
    required String userId,
    required String vacancyId,
    required String direction,
  }) {
    return _repository.registerSwipe(
      userId: userId,
      vacancyId: vacancyId,
      direction: direction,
    );
  }
}
