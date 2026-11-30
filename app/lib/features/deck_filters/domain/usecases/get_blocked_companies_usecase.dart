import '../entities/deck_filters.dart';
import '../repositories/deck_filters_repository.dart';

class GetBlockedCompaniesUseCase {
  const GetBlockedCompaniesUseCase(this._repository);

  final DeckFiltersRepository _repository;

  Future<List<BlockedCompany>> call(String userId) {
    return _repository.fetchBlockedCompanies(userId);
  }
}
