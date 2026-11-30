import '../repositories/auth_repository.dart';

class UpdateRecruiterProfileUseCase {
  const UpdateRecruiterProfileUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call({
    required String recruiterId,
    required String name,
    required String companyId,
    required String companyName,
    required String companyDescription,
    required String companyMonogram,
  }) {
    return _repository.updateRecruiterProfile(
      recruiterId: recruiterId,
      name: name,
      companyId: companyId,
      companyName: companyName,
      companyDescription: companyDescription,
      companyMonogram: companyMonogram,
    );
  }
}
