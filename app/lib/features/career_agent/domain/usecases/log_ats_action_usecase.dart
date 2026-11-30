import '../repositories/career_agent_repository.dart';

class LogAtsActionUseCase {
  const LogAtsActionUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<void> call({
    required String userId,
    String? vacancyId,
    required String action,
    Map<String, dynamic> detail = const {},
  }) {
    return _repository.logAction(
      userId: userId,
      vacancyId: vacancyId,
      action: action,
      detail: detail,
    );
  }
}
