import '../entities/career_agent.dart';
import '../repositories/career_agent_repository.dart';

class GetAtsLogUseCase {
  const GetAtsLogUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<List<AtsLogEntry>> call(String userId) {
    return _repository.fetchAtsLog(userId);
  }
}
