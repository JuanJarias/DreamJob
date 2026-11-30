import '../entities/interview.dart';
import '../repositories/interviews_repository.dart';

class RescheduleInterviewUseCase {
  const RescheduleInterviewUseCase(this._repository);

  final InterviewsRepository _repository;

  Future<InterviewRecord> call({
    required String interviewId,
    required String stage,
    required DateTime dateTime,
    required String modality,
    required String accessDetail,
    String? preparationNotes,
  }) {
    return _repository.rescheduleInterview(
      interviewId: interviewId,
      stage: stage,
      dateTime: dateTime,
      modality: modality,
      accessDetail: accessDetail,
      preparationNotes: preparationNotes,
    );
  }
}
