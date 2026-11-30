import '../entities/vacancy.dart';
import '../repositories/vacancies_repository.dart';

class UpdateVacancyUseCase {
  const UpdateVacancyUseCase(this._repository);

  final VacanciesRepository _repository;

  Future<Vacancy> call({
    required Vacancy vacancy,
    required List<String> technologyIds,
  }) {
    return _repository.updateVacancy(
      vacancy: vacancy,
      technologyIds: technologyIds,
    );
  }
}
