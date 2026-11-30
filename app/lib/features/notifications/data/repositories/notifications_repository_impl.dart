import '../../../../core/error/guard.dart';
import '../../../../core/error/supabase_error_mapper.dart';
import '../datasources/notifications_remote_data_source.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this._dataSource);

  final NotificationsRemoteDataSource _dataSource;

  @override
  Future<List<AppNotification>> fetchNotifications(String userId) {
    return guardFailure(
      () => _dataSource.fetchNotifications(userId),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<void> markAsRead(String notificationId) {
    return guardFailure(
      () => _dataSource.markAsRead(notificationId),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<void> markAllAsRead(String userId) {
    return guardFailure(
      () => _dataSource.markAllAsRead(userId),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Stream<AppNotification> watchIncoming(String userId) {
    return guardFailureStream(
      _dataSource.watchIncoming(userId),
      SupabaseErrorMapper.describe,
    );
  }
}
