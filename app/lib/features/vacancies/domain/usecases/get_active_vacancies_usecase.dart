import '../entities/vacancy.dart';
import '../repositories/vacancies_repository.dart';

class GetActiveVacanciesUseCase {
  const GetActiveVacanciesUseCase(this._repository);

  final VacanciesRepository _repository;

  Future<List<Vacancy>> call() {
    return _repository.getActiveVacancies();
  }
}
