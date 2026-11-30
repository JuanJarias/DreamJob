import '../repositories/auth_repository.dart';

class UpdateCandidatePreferencesUseCase {
  const UpdateCandidatePreferencesUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call({
    required String userId,
    required String preferredModality,
    int? minimumSalary,
    required String seniority,
    required List<String> technologyIds,
  }) {
    return _repository.updateCandidatePreferences(
      userId: userId,
      preferredModality: preferredModality,
      minimumSalary: minimumSalary,
      seniority: seniority,
      technologyIds: technologyIds,
    );
  }
}
