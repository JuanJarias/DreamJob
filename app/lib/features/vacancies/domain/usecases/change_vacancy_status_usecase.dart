import '../entities/vacancy.dart';
import '../repositories/vacancies_repository.dart';

class ChangeVacancyStatusUseCase {
  const ChangeVacancyStatusUseCase(this._repository);

  final VacanciesRepository _repository;

  Future<Vacancy> call({required String vacancyId, required String newStatus}) {
    return _repository.changeVacancyStatus(
      vacancyId: vacancyId,
      newStatus: newStatus,
    );
  }
}
