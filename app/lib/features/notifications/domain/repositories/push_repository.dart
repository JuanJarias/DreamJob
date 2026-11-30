abstract class PushRepository {
  /// Asks for permission, gets this device's push token and links it to the
  /// signed-in user. Does nothing where push is not available.
  Future<void> registerDevice();

  /// Unlinks this device so the next account on the phone does not receive
  /// the previous user's notifications. Must run before signing out.
  Future<void> unregisterDevice();
}
