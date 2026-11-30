import '../repositories/push_repository.dart';

/// Links this phone to the signed-in user for push notifications (#54).
class RegisterPushDeviceUseCase {
  const RegisterPushDeviceUseCase(this._repository);

  final PushRepository _repository;

  Future<void> call() => _repository.registerDevice();
}
