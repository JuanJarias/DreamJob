import '../entities/vacancy.dart';
import '../repositories/vacancies_repository.dart';

class GetCompanyVacanciesUseCase {
  const GetCompanyVacanciesUseCase(this._repository);

  final VacanciesRepository _repository;

  Future<List<Vacancy>> call(String companyId) {
    return _repository.getCompanyVacancies(companyId);
  }
}
