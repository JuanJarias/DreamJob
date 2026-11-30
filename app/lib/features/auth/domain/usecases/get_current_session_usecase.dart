import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class GetCurrentSessionUseCase {
  const GetCurrentSessionUseCase(this._repository);

  final AuthRepository _repository;

  AuthSession? call() {
    return _repository.getCurrentSession();
  }
}
