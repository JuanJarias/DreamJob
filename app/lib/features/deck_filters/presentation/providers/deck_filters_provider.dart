import 'package:flutter/foundation.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../domain/entities/deck_filters.dart';
import '../../../../core/error/failure.dart';
import '../../domain/usecases/get_blocked_companies_usecase.dart';
import '../../domain/usecases/get_strict_salary_filter_usecase.dart';
import '../../domain/usecases/block_company_usecase.dart';
import '../../domain/usecases/unblock_company_usecase.dart';
import '../../domain/usecases/update_strict_salary_filter_usecase.dart';

class DeckFiltersProvider extends ChangeNotifier {
  DeckFiltersProvider({
    required this._getBlockedCompanies,
    required this._getStrictSalaryFilter,
    required this._blockCompany,
    required this._unblockCompany,
    required this._updateStrictSalaryFilter,
  });

  final GetBlockedCompaniesUseCase _getBlockedCompanies;
  final GetStrictSalaryFilterUseCase _getStrictSalaryFilter;
  final BlockCompanyUseCase _blockCompany;
  final UnblockCompanyUseCase _unblockCompany;
  final UpdateStrictSalaryFilterUseCase _updateStrictSalaryFilter;

  bool _loading = false;
  bool _saving = false;
  String? _error;
  String? _loadedUserId;
  List<BlockedCompany> _blockedCompanies = [];
  bool _strictSalary = false;

  bool get loading => _loading;
  bool get saving => _saving;
  String? get error => _error;
  List<BlockedCompany> get blockedCompanies => _blockedCompanies;
  bool get strictSalary => _strictSalary;

  bool isBlocked(String companyId) =>
      _blockedCompanies.any((c) => c.companyId == companyId);

  DeckFilters filtersFor(CandidateProfile? candidate) {
    return DeckFilters(
      blockedCompanyIds: _blockedCompanies.map((c) => c.companyId).toSet(),
      strictSalary: _strictSalary,
      minimumSalary: candidate?.salarioMinimo,
    );
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<void> load(String userId, {bool forceRefresh = false}) async {
    if (_loadedUserId == userId && !forceRefresh) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait<Object>([
        _getBlockedCompanies(userId),
        _getStrictSalaryFilter(userId),
      ]);
      _blockedCompanies = results[0] as List<BlockedCompany>;
      _strictSalary = results[1] as bool;
      _loadedUserId = userId;
    } catch (e) {
      _error = failureMessage(
        e,
        fallback: 'No pudimos cargar tus filtros del mazo, intenta de nuevo',
      );
    }
    _loading = false;
    notifyListeners();
  }

  Future<bool> blockCompany({
    required String userId,
    required CompanyProfile company,
  }) async {
    if (isBlocked(company.id)) return true;
    _saving = true;
    _error = null;
    notifyListeners();

    try {
      final created = await _blockCompany(
        userId: userId,
        company: BlockedCompany(
          companyId: company.id,
          companyName: company.nombre,
          companyMonogram: company.monograma,
        ),
      );
      _blockedCompanies = [created, ..._blockedCompanies];
      _saving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _saving = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos bloquear la empresa, intenta de nuevo',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> unblockCompany({
    required String userId,
    required String companyId,
  }) async {
    _saving = true;
    _error = null;
    notifyListeners();

    try {
      await _unblockCompany(userId: userId, companyId: companyId);
      _blockedCompanies = _blockedCompanies
          .where((c) => c.companyId != companyId)
          .toList();
      _saving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _saving = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos desbloquear la empresa, intenta de nuevo',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> setStrictSalary({
    required String userId,
    required bool enabled,
  }) async {
    final previous = _strictSalary;
    _strictSalary = enabled;
    _saving = true;
    _error = null;
    notifyListeners();

    try {
      await _updateStrictSalaryFilter(userId: userId, enabled: enabled);
      _saving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _strictSalary = previous;
      _saving = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos guardar el filtro salarial, intenta de nuevo',
      );
      notifyListeners();
      return false;
    }
  }
}
