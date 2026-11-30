import '../entities/vacancy.dart';

abstract class VacanciesRepository {
  Future<List<Technology>> getTechnologyCatalog();

  Future<Vacancy> createVacancy({
    required Vacancy vacancy,
    required List<String> technologyIds,
  });

  Future<Vacancy> updateVacancy({
    required Vacancy vacancy,
    required List<String> technologyIds,
  });

  Future<List<Vacancy>> getCompanyVacancies(String companyId);

  Future<List<Vacancy>> getActiveVacancies();

  Future<Vacancy?> getVacancyById(String id);

  Future<Vacancy> changeVacancyStatus({
    required String vacancyId,
    required String newStatus,
  });
}
