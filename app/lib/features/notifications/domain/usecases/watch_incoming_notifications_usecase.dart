import '../entities/app_notification.dart';
import '../repositories/notifications_repository.dart';

/// Emits every notification created for the user while the stream is listened to.
class WatchIncomingNotificationsUseCase {
  const WatchIncomingNotificationsUseCase(this._repository);

  final NotificationsRepository _repository;

  Stream<AppNotification> call(String userId) {
    return _repository.watchIncoming(userId);
  }
}
