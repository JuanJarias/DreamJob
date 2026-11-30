import '../entities/interview.dart';
import '../repositories/interviews_repository.dart';

class CancelInterviewUseCase {
  const CancelInterviewUseCase(this._repository);

  final InterviewsRepository _repository;

  Future<InterviewRecord> call({
    required String interviewId,
    required String reason,
  }) {
    return _repository.cancelInterview(
      interviewId: interviewId,
      reason: reason,
    );
  }
}
