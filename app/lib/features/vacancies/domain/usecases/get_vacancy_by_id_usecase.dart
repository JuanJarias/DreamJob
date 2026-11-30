import '../entities/vacancy.dart';
import '../repositories/vacancies_repository.dart';

class GetVacancyByIdUseCase {
  const GetVacancyByIdUseCase(this._repository);

  final VacanciesRepository _repository;

  Future<Vacancy?> call(String id) {
    return _repository.getVacancyById(id);
  }
}
