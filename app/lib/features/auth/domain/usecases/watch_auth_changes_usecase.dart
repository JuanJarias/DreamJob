import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Emits every sign-in, sign-out and token refresh.
class WatchAuthChangesUseCase {
  const WatchAuthChangesUseCase(this._repository);

  final AuthRepository _repository;

  Stream<AuthChange> call() {
    return _repository.watchAuthChanges();
  }
}
