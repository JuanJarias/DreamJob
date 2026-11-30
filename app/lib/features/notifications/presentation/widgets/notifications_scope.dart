import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/presentation/theme.dart';
import '../../domain/entities/app_notification.dart';
import '../providers/notifications_provider.dart';

/// Keeps the real-time subscription alive for the signed-in user and shows an
/// in-app alert for every notification that arrives.
class NotificationsScope extends StatefulWidget {
  final String userId;
  final Widget child;

  const NotificationsScope({
    super.key,
    required this.userId,
    required this.child,
  });

  @override
  State<NotificationsScope> createState() => _NotificationsScopeState();
}

class _NotificationsScopeState extends State<NotificationsScope> {
  NotificationsProvider? _provider;
  StreamSubscription<AppNotification>? _subscription;

  @override
  void initState() {
    super.initState();
    _provider = context.read<NotificationsProvider?>();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant NotificationsScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _subscription?.cancel();
      _subscribe();
    }
  }

  void _subscribe() {
    final provider = _provider;
    if (provider == null || widget.userId.isEmpty) return;
    _subscription = provider.incoming.listen(_showAlert);
    provider.start(widget.userId);
  }

  void _showAlert(AppNotification notification) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        key: const Key('incoming_notification_alert'),
        backgroundColor: DjColors.navy,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
        duration: const Duration(seconds: 5),
        content: Row(
          children: [
            const Icon(Icons.notifications_active, color: DjColors.skySoft),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(notification.body),
                ],
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'Ver',
          textColor: DjColors.skySoft,
          onPressed: () => Navigator.pushNamed(context, '/notifications'),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _provider?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
