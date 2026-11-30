import '../entities/deck_filters.dart';

abstract class DeckFiltersRepository {
  Future<List<BlockedCompany>> fetchBlockedCompanies(String userId);

  Future<BlockedCompany> blockCompany({
    required String userId,
    required BlockedCompany company,
  });

  Future<void> unblockCompany({
    required String userId,
    required String companyId,
  });

  Future<bool> fetchStrictSalaryFilter(String userId);

  Future<void> updateStrictSalaryFilter({
    required String userId,
    required bool enabled,
  });
}
