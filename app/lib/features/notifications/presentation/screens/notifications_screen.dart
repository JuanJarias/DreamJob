import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/widgets/auth_error_banner.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/app_notification.dart';
import '../providers/notifications_provider.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationsProvider>();
    final items = provider.items;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(child: CircleBack(onTap: () => Navigator.pop(context))),
        ),
        title: const Text(
          'Notificaciones',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (provider.unreadCount > 0)
            TextButton(
              key: const Key('btn_mark_all_read'),
              onPressed: provider.markAllAsRead,
              child: const Text('Marcar todas'),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: DjColors.navy,
          onRefresh: provider.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              if (provider.error != null) ...[
                AuthErrorBanner(error: provider.error),
                const SizedBox(height: 16),
              ],
              if (provider.loading && items.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
                    ),
                  ),
                )
              else if (items.isEmpty)
                const _EmptyNotifications()
              else
                ...items.map(
                  (n) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _NotificationCard(
                      notification: n,
                      onTap: () => provider.markAsRead(n.id),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      key: Key('notifications_empty'),
      padding: EdgeInsets.only(top: 80),
      child: Column(
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 48,
            color: DjColors.muted,
          ),
          SizedBox(height: 16),
          Text(
            'No tienes notificaciones',
            style: TextStyle(
              color: DjColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Te avisaremos aquí cuando tengas un match, cambie el estado de una postulación o se agende una entrevista.',
            textAlign: TextAlign.center,
            style: TextStyle(color: DjColors.muted, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationCard({required this.notification, required this.onTap});

  IconData get _icon {
    switch (notification.type) {
      case NotificationTypes.newMatch:
        return Icons.handshake_outlined;
      case NotificationTypes.interviewScheduled:
        return Icons.event_available_outlined;
      case NotificationTypes.newApplicant:
        return Icons.person_add_alt_outlined;
      default:
        return Icons.sync_alt;
    }
  }

  @override
  Widget build(BuildContext context) {
    final createdAt = notification.createdAt;
    final unread = !notification.read;

    return GestureDetector(
      key: Key('notification_${notification.id}'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: unread ? DjColors.tint : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: unread ? DjColors.skySoft : DjColors.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_icon, color: DjColors.navy),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: TextStyle(
                      color: DjColors.ink,
                      fontSize: 15,
                      fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification.body,
                    style: const TextStyle(
                      color: DjColors.ink,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  if (createdAt != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      formatShortDateTime(createdAt.toLocal()),
                      style: const TextStyle(
                        color: DjColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (unread)
              Container(
                key: const Key('notification_unread_dot'),
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 6, left: 8),
                decoration: const BoxDecoration(
                  color: DjColors.errorInk,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
