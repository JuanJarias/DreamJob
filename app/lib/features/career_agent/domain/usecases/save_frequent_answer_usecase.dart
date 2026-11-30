import '../entities/career_agent.dart';
import '../repositories/career_agent_repository.dart';

class SaveFrequentAnswerUseCase {
  const SaveFrequentAnswerUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<FrequentAnswer> call({
    required String userId,
    String? id,
    required String question,
    required String answer,
  }) {
    return _repository.saveFrequentAnswer(
      userId: userId,
      id: id,
      question: question,
      answer: answer,
    );
  }
}
