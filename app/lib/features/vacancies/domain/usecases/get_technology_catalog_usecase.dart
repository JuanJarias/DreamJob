import '../entities/technology.dart';
import '../entities/vacancy.dart';
import '../repositories/vacancies_repository.dart';

class GetTechnologyCatalogUseCase {
  const GetTechnologyCatalogUseCase(this._repository);

  final VacanciesRepository _repository;

  Future<List<Technology>> call() {
    return _repository.getTechnologyCatalog();
  }
}
