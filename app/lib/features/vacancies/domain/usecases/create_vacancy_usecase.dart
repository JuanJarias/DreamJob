import '../entities/vacancy.dart';
import '../repositories/vacancies_repository.dart';

class CreateVacancyUseCase {
  const CreateVacancyUseCase(this._repository);

  final VacanciesRepository _repository;

  Future<Vacancy> call({
    required Vacancy vacancy,
    required List<String> technologyIds,
  }) {
    return _repository.createVacancy(
      vacancy: vacancy,
      technologyIds: technologyIds,
    );
  }
}
