import '../repositories/auth_repository.dart';

/// Links Google to the signed-in account so Gmail can be read.
class ConnectGoogleAccountUseCase {
  const ConnectGoogleAccountUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call() {
    return _repository.connectGoogleAccount();
  }
}
