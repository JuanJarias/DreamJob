import '../../../vacancies/domain/entities/vacancy.dart';

class BlockedCompany {
  final String companyId;
  final String companyName;
  final String companyMonogram;
  final DateTime? blockedAt;

  const BlockedCompany({
    required this.companyId,
    required this.companyName,
    required this.companyMonogram,
    this.blockedAt,
  });

}

/// Rules that remove vacancies from the candidate deck before they are shown.
class DeckFilters {
  final Set<String> blockedCompanyIds;
  final bool strictSalary;
  final int? minimumSalary;

  const DeckFilters({
    this.blockedCompanyIds = const {},
    this.strictSalary = false,
    this.minimumSalary,
  });

  static const DeckFilters none = DeckFilters();

  /// A salary range counts as verified only when the recruiter declared both
  /// bounds, so the candidate knows the real ceiling of the offer.
  static bool hasVerifiedSalaryRange(Vacancy vacancy) {
    return vacancy.salarioMin != null && vacancy.salarioMax != null;
  }

  bool allows(Vacancy vacancy) {
    if (blockedCompanyIds.contains(vacancy.empresaId)) return false;
    if (!strictSalary) return true;
    if (!hasVerifiedSalaryRange(vacancy)) return false;
    final minimum = minimumSalary;
    return minimum == null || vacancy.salarioMax! >= minimum;
  }

  List<Vacancy> apply(List<Vacancy> vacancies) {
    return vacancies.where(allows).toList();
  }
}
