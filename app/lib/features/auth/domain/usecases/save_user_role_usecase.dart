import '../entities/profiles.dart';
import '../repositories/auth_repository.dart';

class SaveUserRoleUseCase {
  const SaveUserRoleUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call(UserRole role) {
    return _repository.saveUserRole(role);
  }
}
