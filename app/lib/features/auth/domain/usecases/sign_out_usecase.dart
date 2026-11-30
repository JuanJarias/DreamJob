import '../../../notifications/domain/repositories/push_repository.dart';
import '../repositories/auth_repository.dart';

/// Unlinks this phone from push notifications while the session is still
/// valid, then signs out. A failed unlink never blocks signing out.
class SignOutUseCase {
  const SignOutUseCase(this._repository, this._push);

  final AuthRepository _repository;
  final PushRepository _push;

  Future<void> call() async {
    try {
      await _push.unregisterDevice().timeout(const Duration(seconds: 5));
    } catch (_) {
      // The server also drops tokens that FCM reports as no longer valid.
    }
    await _repository.signOut();
  }
}
