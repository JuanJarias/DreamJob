import '../entities/profiles.dart';
import '../repositories/auth_repository.dart';

class GetCandidateProfileUseCase {
  const GetCandidateProfileUseCase(this._repository);

  final AuthRepository _repository;

  Future<CandidateProfile> call(String userId) {
    return _repository.getCandidateProfile(userId);
  }
}
