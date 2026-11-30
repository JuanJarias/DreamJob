import '../../../auth/domain/entities/profiles.dart';
import '../entities/interview.dart';

abstract class InterviewsRepository {
  Future<List<InterviewRecord>> getUserInterviews({
    required String userId,
    required UserRole role,
    String? companyId,
  });

  Future<InterviewRecord> scheduleInterview({
    required String matchId,
    String? applicationId,
    required String stage,
    required DateTime dateTime,
    required String modality,
    required String accessDetail,
    String? preparationNotes,
  });

  Future<InterviewRecord> rescheduleInterview({
    required String interviewId,
    required String stage,
    required DateTime dateTime,
    required String modality,
    required String accessDetail,
    String? preparationNotes,
  });

  Future<InterviewRecord> cancelInterview({
    required String interviewId,
    required String reason,
  });

  Future<InterviewRecord> markInterviewCompleted({required String interviewId});

  Future<InterviewRecord> saveCandidateNote({
    required String interviewId,
    required String note,
  });
}
