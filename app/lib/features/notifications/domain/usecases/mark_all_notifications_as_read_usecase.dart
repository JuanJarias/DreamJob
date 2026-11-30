import '../repositories/notifications_repository.dart';

class MarkAllNotificationsAsReadUseCase {
  const MarkAllNotificationsAsReadUseCase(this._repository);

  final NotificationsRepository _repository;

  Future<void> call(String userId) {
    return _repository.markAllAsRead(userId);
  }
}
