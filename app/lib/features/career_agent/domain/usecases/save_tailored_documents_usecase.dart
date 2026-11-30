import '../entities/career_agent.dart';
import '../repositories/career_agent_repository.dart';

class SaveTailoredDocumentsUseCase {
  const SaveTailoredDocumentsUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<void> call({
    required String userId,
    required String vacancyId,
    required TailoredDocuments documents,
    required int initialScore,
    required int finalScore,
    required List<String> covered,
    required List<String> missing,
  }) {
    return _repository.saveTailoredDocuments(
      userId: userId,
      vacancyId: vacancyId,
      documents: documents,
      initialScore: initialScore,
      finalScore: finalScore,
      covered: covered,
      missing: missing,
    );
  }
}
