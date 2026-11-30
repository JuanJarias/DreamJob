import '../repositories/career_agent_repository.dart';

/// Asks the agent for one answer per question, in the same order.
class DraftFormAnswersUseCase {
  const DraftFormAnswersUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<List<String>> call({
    String? vacancyId,
    required List<String> questions,
  }) {
    return _repository.draftFormAnswers(
      vacancyId: vacancyId,
      questions: questions,
    );
  }
}
