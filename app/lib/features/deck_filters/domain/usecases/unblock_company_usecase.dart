import '../repositories/deck_filters_repository.dart';

class UnblockCompanyUseCase {
  const UnblockCompanyUseCase(this._repository);

  final DeckFiltersRepository _repository;

  Future<void> call({required String userId, required String companyId}) {
    return _repository.unblockCompany(userId: userId, companyId: companyId);
  }
}
