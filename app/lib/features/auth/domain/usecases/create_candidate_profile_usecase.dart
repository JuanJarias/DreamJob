import '../entities/profiles.dart';
import '../repositories/auth_repository.dart';

class CreateCandidateProfileUseCase {
  const CreateCandidateProfileUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call(CandidateProfile profile) {
    return _repository.createCandidateProfile(profile);
  }
}
