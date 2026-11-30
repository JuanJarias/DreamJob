import '../entities/interview.dart';
import '../repositories/interviews_repository.dart';

class MarkInterviewCompletedUseCase {
  const MarkInterviewCompletedUseCase(this._repository);

  final InterviewsRepository _repository;

  Future<InterviewRecord> call({required String interviewId}) {
    return _repository.markInterviewCompleted(interviewId: interviewId);
  }
}
