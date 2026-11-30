import '../entities/profiles.dart';
import '../repositories/auth_repository.dart';

class GetRecruiterProfileUseCase {
  const GetRecruiterProfileUseCase(this._repository);

  final AuthRepository _repository;

  Future<RecruiterProfile> call(String userId) {
    return _repository.getRecruiterProfile(userId);
  }
}
