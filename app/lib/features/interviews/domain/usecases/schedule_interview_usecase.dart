import '../entities/interview.dart';
import '../repositories/interviews_repository.dart';

class ScheduleInterviewUseCase {
  const ScheduleInterviewUseCase(this._repository);

  final InterviewsRepository _repository;

  Future<InterviewRecord> call({
    required String matchId,
    String? applicationId,
    required String stage,
    required DateTime dateTime,
    required String modality,
    required String accessDetail,
    String? preparationNotes,
  }) {
    return _repository.scheduleInterview(
      matchId: matchId,
      applicationId: applicationId,
      stage: stage,
      dateTime: dateTime,
      modality: modality,
      accessDetail: accessDetail,
      preparationNotes: preparationNotes,
    );
  }
}
