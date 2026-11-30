import '../entities/application.dart';
import '../repositories/applications_repository.dart';
import '../../../vacancies/domain/entities/vacancy.dart';

class GetVacancyApplicantsUseCase {
  const GetVacancyApplicantsUseCase(this._repository);

  final ApplicationsRepository _repository;

  Future<List<VacancyApplicantRecord>> call(
    String vacancyId, {
    Vacancy? vacancy,
  }) {
    return _repository.getVacancyApplicants(vacancyId, vacancy: vacancy);
  }
}
