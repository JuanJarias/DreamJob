import '../entities/application.dart';
import '../repositories/applications_repository.dart';
import '../../../auth/domain/entities/profiles.dart';

class GetUserMatchesUseCase {
  const GetUserMatchesUseCase(this._repository);

  final ApplicationsRepository _repository;

  Future<List<MatchRecord>> call({
    required String userId,
    required UserRole role,
    String? companyId,
  }) {
    return _repository.getUserMatches(
      userId: userId,
      role: role,
      companyId: companyId,
    );
  }
}
