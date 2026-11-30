import '../entities/profiles.dart';
import '../repositories/auth_repository.dart';

/// Candidate profile of a Google account, or null when it was never created.
class FindCandidateProfileUseCase {
  const FindCandidateProfileUseCase(this._repository);

  final AuthRepository _repository;

  Future<CandidateProfile?> call(String userId) {
    return _repository.findCandidateProfile(userId);
  }
}
