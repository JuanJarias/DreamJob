import '../entities/app_notification.dart';

abstract class NotificationsRepository {
  Future<List<AppNotification>> fetchNotifications(String userId);

  Future<void> markAsRead(String notificationId);

  Future<void> markAllAsRead(String userId);

  /// Emits every notification created for the user while the stream is listened to.
  Stream<AppNotification> watchIncoming(String userId);
}
