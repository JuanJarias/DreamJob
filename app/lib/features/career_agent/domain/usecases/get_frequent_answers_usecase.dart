import '../entities/career_agent.dart';
import '../repositories/career_agent_repository.dart';

class GetFrequentAnswersUseCase {
  const GetFrequentAnswersUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<List<FrequentAnswer>> call(String userId) {
    return _repository.fetchFrequentAnswers(userId);
  }
}
