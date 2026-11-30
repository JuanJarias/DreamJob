import '../../../../core/error/guard.dart';
import '../../../../core/error/supabase_error_mapper.dart';
import '../datasources/deck_filters_remote_data_source.dart';
import '../../domain/entities/deck_filters.dart';
import '../../domain/repositories/deck_filters_repository.dart';

class DeckFiltersRepositoryImpl implements DeckFiltersRepository {
  DeckFiltersRepositoryImpl(this._dataSource);

  final DeckFiltersRemoteDataSource _dataSource;

  @override
  Future<List<BlockedCompany>> fetchBlockedCompanies(String userId) {
    return guardFailure(
      () => _dataSource.fetchBlockedCompanies(userId),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<BlockedCompany> blockCompany({
    required String userId,
    required BlockedCompany company,
  }) {
    return guardFailure(
      () => _dataSource.blockCompany(userId: userId, company: company),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<void> unblockCompany({
    required String userId,
    required String companyId,
  }) {
    return guardFailure(
      () => _dataSource.unblockCompany(userId: userId, companyId: companyId),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<bool> fetchStrictSalaryFilter(String userId) {
    return guardFailure(
      () => _dataSource.fetchStrictSalaryFilter(userId),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<void> updateStrictSalaryFilter({
    required String userId,
    required bool enabled,
  }) {
    return guardFailure(
      () => _dataSource.updateStrictSalaryFilter(
        userId: userId,
        enabled: enabled,
      ),
      SupabaseErrorMapper.describe,
    );
  }
}
