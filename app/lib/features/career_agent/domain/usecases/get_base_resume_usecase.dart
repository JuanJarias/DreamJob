import '../repositories/career_agent_repository.dart';

class GetBaseResumeUseCase {
  const GetBaseResumeUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<String?> call(String userId) {
    return _repository.fetchBaseResume(userId);
  }
}
