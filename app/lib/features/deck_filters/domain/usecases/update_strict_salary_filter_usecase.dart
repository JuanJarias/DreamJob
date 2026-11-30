import '../repositories/deck_filters_repository.dart';

class UpdateStrictSalaryFilterUseCase {
  const UpdateStrictSalaryFilterUseCase(this._repository);

  final DeckFiltersRepository _repository;

  Future<void> call({required String userId, required bool enabled}) {
    return _repository.updateStrictSalaryFilter(
      userId: userId,
      enabled: enabled,
    );
  }
}
