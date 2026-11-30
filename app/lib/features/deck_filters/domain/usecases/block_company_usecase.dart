import '../entities/deck_filters.dart';
import '../repositories/deck_filters_repository.dart';

class BlockCompanyUseCase {
  const BlockCompanyUseCase(this._repository);

  final DeckFiltersRepository _repository;

  Future<BlockedCompany> call({
    required String userId,
    required BlockedCompany company,
  }) {
    return _repository.blockCompany(userId: userId, company: company);
  }
}
