import '../entities/swipe.dart';

abstract class SwipesRepository {
  Future<List<SwipeRecord>> getCandidateSwipes(String userId);

  Future<SwipeRecord> registerSwipe({
    required String userId,
    required String vacancyId,
    required String direction,
  });

  Future<void> deleteSwipe(String swipeId);
}
