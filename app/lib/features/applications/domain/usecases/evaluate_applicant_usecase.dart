import '../entities/application.dart';
import '../repositories/applications_repository.dart';

class EvaluateApplicantUseCase {
  const EvaluateApplicantUseCase(this._repository);

  final ApplicationsRepository _repository;

  Future<EvaluationResult> call({
    required String vacancyId,
    required String userId,
    required bool approved,
    String? note,
  }) {
    return _repository.evaluateApplicant(
      vacancyId: vacancyId,
      userId: userId,
      approved: approved,
      note: note,
    );
  }
}
