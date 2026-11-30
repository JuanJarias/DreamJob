import '../repositories/career_agent_repository.dart';

/// Reads the text of a resume uploaded as PDF or Word (.docx).
class ExtractResumeTextUseCase {
  const ExtractResumeTextUseCase(this._repository);

  final CareerAgentRepository _repository;

  Future<String> call(List<int> bytes) {
    return _repository.extractResumeText(bytes);
  }
}
