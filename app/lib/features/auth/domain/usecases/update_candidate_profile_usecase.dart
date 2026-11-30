import '../repositories/auth_repository.dart';

class UpdateCandidateProfileUseCase {
  const UpdateCandidateProfileUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call({
    required String userId,
    required String name,
    required String city,
    String? summary,
  }) {
    return _repository.updateCandidateProfile(
      userId: userId,
      name: name,
      city: city,
      summary: summary,
    );
  }
}
