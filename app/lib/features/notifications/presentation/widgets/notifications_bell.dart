import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/presentation/theme.dart';
import '../providers/notifications_provider.dart';

/// App bar bell with the unread counter. Renders nothing when the
/// notifications provider is not registered.
class NotificationsBell extends StatelessWidget {
  const NotificationsBell({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationsProvider?>();
    if (provider == null) return const SizedBox.shrink();
    final unread = provider.unreadCount;

    return IconButton(
      key: const Key('btn_notifications_bell'),
      tooltip: 'Notificaciones',
      onPressed: () => Navigator.pushNamed(context, '/notifications'),
      icon: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: DjColors.errorInk,
        label: Text(unread > 9 ? '9+' : '$unread'),
        child: const Icon(
          Icons.notifications_none,
          color: DjColors.ink,
          size: 22,
        ),
      ),
    );
  }
}
