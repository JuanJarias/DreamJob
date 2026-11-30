import 'package:dreamjob/features/deck_filters/data/datasources/deck_filters_remote_data_source.dart';
import 'package:dreamjob/features/deck_filters/domain/entities/deck_filters.dart';

class FakeDeckFiltersRepository implements DeckFiltersRemoteDataSource {
  FakeDeckFiltersRepository({
    List<BlockedCompany>? initialBlocked,
    this.strictSalary = false,
  }) : _blocked = List<BlockedCompany>.from(initialBlocked ?? const []);

  final List<BlockedCompany> _blocked;
  bool strictSalary;
  bool shouldThrow = false;
  int fetchCount = 0;

  void _checkError() {
    if (shouldThrow) throw Exception('Simulated deck filters failure');
  }

  List<BlockedCompany> get snapshot => List.unmodifiable(_blocked);

  @override
  Future<List<BlockedCompany>> fetchBlockedCompanies(String userId) async {
    _checkError();
    fetchCount++;
    return List<BlockedCompany>.from(_blocked);
  }

  @override
  Future<BlockedCompany> blockCompany({
    required String userId,
    required BlockedCompany company,
  }) async {
    _checkError();
    final created = BlockedCompany(
      companyId: company.companyId,
      companyName: company.companyName,
      companyMonogram: company.companyMonogram,
      blockedAt: DateTime(2026, 11, 29),
    );
    _blocked.insert(0, created);
    return created;
  }

  @override
  Future<void> unblockCompany({
    required String userId,
    required String companyId,
  }) async {
    _checkError();
    _blocked.removeWhere((c) => c.companyId == companyId);
  }

  @override
  Future<bool> fetchStrictSalaryFilter(String userId) async {
    _checkError();
    return strictSalary;
  }

  @override
  Future<void> updateStrictSalaryFilter({
    required String userId,
    required bool enabled,
  }) async {
    _checkError();
    strictSalary = enabled;
  }
}
