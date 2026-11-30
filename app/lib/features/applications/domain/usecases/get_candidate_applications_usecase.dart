import '../entities/application.dart';
import '../repositories/applications_repository.dart';

class GetCandidateApplicationsUseCase {
  const GetCandidateApplicationsUseCase(this._repository);

  final ApplicationsRepository _repository;

  Future<List<CandidateApplicationRecord>> call(String userId) {
    return _repository.getCandidateApplications(userId);
  }
}
