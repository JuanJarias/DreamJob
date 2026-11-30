import '../repositories/auth_repository.dart';

class RegisterRecruiterUseCase {
  const RegisterRecruiterUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call({
    required String name,
    required String email,
    required String companyName,
    required String companyDescription,
    required String companyMonogram,
  }) {
    return _repository.registerRecruiter(
      name: name,
      email: email,
      companyName: companyName,
      companyDescription: companyDescription,
      companyMonogram: companyMonogram,
    );
  }
}
