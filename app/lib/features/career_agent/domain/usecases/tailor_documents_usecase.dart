import '../entities/career_agent.dart';
import '../repositories/career_agent_repository.dart';

class TailorDocumentsUseCase {
  const TailorDocumentsUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<TailoredDocuments> call(String vacancyId) {
    return _repository.tailorDocuments(vacancyId);
  }
}
