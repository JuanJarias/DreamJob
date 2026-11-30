import '../entities/auth_session.dart';
import '../entities/profiles.dart';
import '../repositories/auth_repository.dart';

class SignUpUseCase {
  const SignUpUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthUser?> call({
    required String email,
    required String password,
    required UserRole role,
  }) {
    return _repository.signUp(email: email, password: password, role: role);
  }
}
