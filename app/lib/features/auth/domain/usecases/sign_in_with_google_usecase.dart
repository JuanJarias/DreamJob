import '../repositories/auth_repository.dart';

/// Opens the Google consent screen. The session arrives later through the auth changes stream.
class SignInWithGoogleUseCase {
  const SignInWithGoogleUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call() {
    return _repository.signInWithGoogle();
  }
}
