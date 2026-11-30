import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../domain/entities/app_notification.dart';
import '../../../../core/error/failure.dart';
import '../../domain/usecases/watch_incoming_notifications_usecase.dart';
import '../../domain/usecases/get_notifications_usecase.dart';
import '../../domain/usecases/mark_notification_as_read_usecase.dart';
import '../../domain/usecases/mark_all_notifications_as_read_usecase.dart';
import '../../domain/usecases/register_push_device_usecase.dart';

class NotificationsProvider extends ChangeNotifier {
  NotificationsProvider({
    required this._watchIncomingNotifications,
    required this._getNotifications,
    required this._markNotificationAsRead,
    required this._markAllNotificationsAsRead,
    required this._registerPushDevice,
  });

  final WatchIncomingNotificationsUseCase _watchIncomingNotifications;
  final GetNotificationsUseCase _getNotifications;
  final MarkNotificationAsReadUseCase _markNotificationAsRead;
  final MarkAllNotificationsAsReadUseCase _markAllNotificationsAsRead;
  final RegisterPushDeviceUseCase _registerPushDevice;
  final StreamController<AppNotification> _incoming =
      StreamController<AppNotification>.broadcast();

  StreamSubscription<AppNotification>? _subscription;
  String? _userId;
  bool _loading = false;
  String? _error;
  List<AppNotification> _items = [];

  bool get loading => _loading;
  String? get error => _error;
  String? get userId => _userId;
  List<AppNotification> get items => _items;
  int get unreadCount => _items.where((n) => !n.read).length;

  /// New notifications received in real time, used to show in-app alerts.
  Stream<AppNotification> get incoming => _incoming.stream;

  Future<void> start(String userId) async {
    if (_userId == userId) return;
    await stop();
    _userId = userId;
    // Without real time the list still works through refresh, so a broken
    // channel must not take the screen down.
    _subscription = _watchIncomingNotifications(
      userId,
    ).listen(_onIncoming, onError: (Object _) {});
    // Push is a bonus on top of the in-app alerts: if the user denies it or
    // the device has no Google services, the app keeps working.
    unawaited(_registerPushDevice().catchError((Object _) {}));
    await refresh();
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    _userId = null;
    _items = [];
    _error = null;
  }

  Future<void> refresh() async {
    final userId = _userId;
    if (userId == null) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final fetched = await _getNotifications(userId);
      if (_userId != userId) return;
      _items = fetched;
    } catch (e) {
      _error = failureMessage(
        e,
        fallback: 'No pudimos cargar tus notificaciones, intenta de nuevo',
      );
    }
    _loading = false;
    notifyListeners();
  }

  void _onIncoming(AppNotification notification) {
    if (_items.any((n) => n.id == notification.id)) return;
    _items = [notification, ..._items];
    notifyListeners();
    _incoming.add(notification);
  }

  Future<void> markAsRead(String notificationId) async {
    final index = _items.indexWhere((n) => n.id == notificationId);
    if (index == -1 || _items[index].read) return;
    final previous = _items;
    _items = [..._items]..[index] = _items[index].markedAsRead();
    notifyListeners();

    try {
      await _markNotificationAsRead(notificationId);
    } catch (e) {
      _items = previous;
      _error = failureMessage(
        e,
        fallback: 'No pudimos actualizar la notificación',
      );
      notifyListeners();
    }
  }

  Future<void> markAllAsRead() async {
    final userId = _userId;
    if (userId == null || unreadCount == 0) return;
    final previous = _items;
    _items = _items.map((n) => n.read ? n : n.markedAsRead()).toList();
    notifyListeners();

    try {
      await _markAllNotificationsAsRead(userId);
    } catch (e) {
      _items = previous;
      _error = failureMessage(
        e,
        fallback: 'No pudimos actualizar tus notificaciones',
      );
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _incoming.close();
    super.dispose();
  }
}
