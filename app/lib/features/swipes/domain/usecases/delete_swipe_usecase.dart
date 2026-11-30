import '../repositories/swipes_repository.dart';

class DeleteSwipeUseCase {
  const DeleteSwipeUseCase(this._repository);

  final SwipesRepository _repository;

  Future<void> call(String swipeId) {
    return _repository.deleteSwipe(swipeId);
  }
}
