import '../repositories/career_agent_repository.dart';

class SaveBaseResumeUseCase {
  const SaveBaseResumeUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<void> call({required String userId, required String text}) {
    return _repository.saveBaseResume(userId: userId, text: text);
  }
}
