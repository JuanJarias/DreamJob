import '../entities/application.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../vacancies/domain/entities/vacancy.dart';

abstract class ApplicationsRepository {
  Future<List<CandidateApplicationRecord>> getCandidateApplications(
    String userId,
  );

  Future<List<VacancyApplicantRecord>> getVacancyApplicants(
    String vacancyId, {
    Vacancy? vacancy,
  });

  Future<EvaluationResult> evaluateApplicant({
    required String vacancyId,
    required String userId,
    required bool approved,
    String? note,
  });

  Future<void> updateApplicationStatus({
    required String applicationId,
    required String status,
    String? note,
  });

  Future<List<MatchRecord>> getUserMatches({
    required String userId,
    required UserRole role,
    String? companyId,
  });
}
