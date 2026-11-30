import '../repositories/deck_filters_repository.dart';

class GetStrictSalaryFilterUseCase {
  const GetStrictSalaryFilterUseCase(this._repository);

  final DeckFiltersRepository _repository;

  Future<bool> call(String userId) {
    return _repository.fetchStrictSalaryFilter(userId);
  }
}
