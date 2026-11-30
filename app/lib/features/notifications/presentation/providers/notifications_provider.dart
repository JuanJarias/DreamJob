import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../../../core/error/supabase_error_mapper.dart';
import '../../domain/entities/app_notification.dart';
import '../../data/datasources/notifications_remote_data_source.dart';

class NotificationsProvider extends ChangeNotifier {
  NotificationsProvider({NotificationsRepository? repository})
    : _repository = repository ?? SupabaseNotificationsRepository();

  final NotificationsRepository _repository;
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
    _subscription = _repository
        .watchIncoming(userId)
        .listen(_onIncoming, onError: (Object _) {});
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
      final fetched = await _repository.fetchNotifications(userId);
      if (_userId != userId) return;
      _items = fetched;
    } catch (e) {
      _error = VacanciesErrorMapper.map(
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
      await _repository.markAsRead(notificationId);
    } catch (e) {
      _items = previous;
      _error = VacanciesErrorMapper.map(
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
      await _repository.markAllAsRead(userId);
    } catch (e) {
      _items = previous;
      _error = VacanciesErrorMapper.map(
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
