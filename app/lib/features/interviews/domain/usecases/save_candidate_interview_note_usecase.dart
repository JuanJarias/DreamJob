import '../entities/interview.dart';
import '../repositories/interviews_repository.dart';

class SaveCandidateInterviewNoteUseCase {
  const SaveCandidateInterviewNoteUseCase(this._repository);

  final InterviewsRepository _repository;

  Future<InterviewRecord> call({
    required String interviewId,
    required String note,
  }) {
    return _repository.saveCandidateNote(interviewId: interviewId, note: note);
  }
}
