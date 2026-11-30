import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/app_notification.dart';
import '../models/app_notification_model.dart';

abstract class NotificationsRemoteDataSource {
  Future<List<AppNotification>> fetchNotifications(String userId);

  Future<void> markAsRead(String notificationId);

  Future<void> markAllAsRead(String userId);

  /// Emits every notification inserted for [userId] while the stream is
  /// listened to.
  Stream<AppNotification> watchIncoming(String userId);
}

class NotificationsRemoteDataSourceImpl
    implements NotificationsRemoteDataSource {
  NotificationsRemoteDataSourceImpl({SupabaseClient? client})
    : _providedClient = client;

  final SupabaseClient? _providedClient;

  SupabaseClient get _client => _providedClient ?? Supabase.instance.client;

  @override
  Future<List<AppNotification>> fetchNotifications(String userId) async {
    final response = await _client
        .from('notificaciones')
        .select()
        .eq('usuario_id', userId)
        .order('created_at', ascending: false)
        .limit(50);

    return (response as List<dynamic>)
        .map(
          (item) => AppNotificationModel.fromMap(item as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    await _client
        .from('notificaciones')
        .update({'leida': true})
        .eq('id', notificationId);
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    await _client
        .from('notificaciones')
        .update({'leida': true})
        .eq('usuario_id', userId)
        .eq('leida', false);
  }

  @override
  Stream<AppNotification> watchIncoming(String userId) {
    RealtimeChannel? channel;
    late final StreamController<AppNotification> controller;
    controller = StreamController<AppNotification>(
      onListen: () {
        try {
          channel = _client
              .channel('notificaciones:$userId')
              .onPostgresChanges(
                event: PostgresChangeEvent.insert,
                schema: 'public',
                table: 'notificaciones',
                filter: PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: 'usuario_id',
                  value: userId,
                ),
                callback: (payload) {
                  controller.add(
                    AppNotificationModel.fromMap(payload.newRecord),
                  );
                },
              )
              .subscribe();
        } catch (e, stackTrace) {
          controller.addError(e, stackTrace);
        }
      },
      onCancel: () async {
        final active = channel;
        if (active != null) {
          await _client.removeChannel(active);
        }
      },
    );
    return controller.stream;
  }
}
