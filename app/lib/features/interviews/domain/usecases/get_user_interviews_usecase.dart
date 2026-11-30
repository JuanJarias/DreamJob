import '../../../auth/domain/entities/profiles.dart';
import '../entities/interview.dart';
import '../repositories/interviews_repository.dart';

class GetUserInterviewsUseCase {
  const GetUserInterviewsUseCase(this._repository);

  final InterviewsRepository _repository;

  Future<List<InterviewRecord>> call({
    required String userId,
    required UserRole role,
    String? companyId,
  }) {
    return _repository.getUserInterviews(
      userId: userId,
      role: role,
      companyId: companyId,
    );
  }
}
