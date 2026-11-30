import '../repositories/career_agent_repository.dart';

class DeleteFrequentAnswerUseCase {
  const DeleteFrequentAnswerUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<void> call(String id) {
    return _repository.deleteFrequentAnswer(id);
  }
}
