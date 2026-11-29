import 'dart:async';

import 'package:dreamjob/notifications/data/models.dart';
import 'package:dreamjob/notifications/data/notifications_repository.dart';

class FakeNotificationsRepository implements NotificationsRepository {
  FakeNotificationsRepository({List<AppNotification>? initial})
    : _items = List<AppNotification>.from(initial ?? const []);

  final List<AppNotification> _items;
  final StreamController<AppNotification> _live =
      StreamController<AppNotification>.broadcast();
  bool shouldThrow = false;
  final List<String> markedIds = [];
  bool markAllCalled = false;

  void push(AppNotification notification) {
    _items.insert(0, notification);
    _live.add(notification);
  }

  @override
  Future<List<AppNotification>> fetchNotifications(String userId) async {
    if (shouldThrow) throw Exception('Simulated notifications failure');
    return _items.where((n) => n.userId == userId).toList();
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    if (shouldThrow) throw Exception('Simulated notifications failure');
    markedIds.add(notificationId);
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    if (shouldThrow) throw Exception('Simulated notifications failure');
    markAllCalled = true;
  }

  @override
  Stream<AppNotification> watchIncoming(String userId) {
    return _live.stream.where((n) => n.userId == userId);
  }
}
