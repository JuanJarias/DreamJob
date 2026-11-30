import 'package:dreamjob/features/notifications/domain/entities/app_notification.dart';
import 'package:dreamjob/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:dreamjob/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:dreamjob/features/notifications/presentation/widgets/notifications_bell.dart';
import 'package:dreamjob/features/notifications/presentation/widgets/notifications_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'fakes/fake_notifications_repository.dart';
import 'helpers/providers.dart';

void main() {
  AppNotification build(
    String id, {
    String userId = 'cand-1',
    String type = NotificationTypes.newMatch,
    String title = '¡Tienes un nuevo match!',
    bool read = false,
  }) {
    return AppNotification(
      id: id,
      userId: userId,
      type: type,
      title: title,
      body: 'NovaTech Labs aprobó tu postulación a Flutter Semi-Senior.',
      read: read,
      createdAt: DateTime(2026, 11, 29, 10, 30),
    );
  }

  group('#54 NotificationsProvider', () {
    test('Loads the history and counts unread notifications', () async {
      final repo = FakeNotificationsRepository(
        initial: [build('n1'), build('n2', read: true)],
      );
      final provider = buildNotificationsProvider(repository: repo);

      await provider.start('cand-1');

      expect(provider.items.length, 2);
      expect(provider.unreadCount, 1);
      provider.dispose();
    });

    test('Real-time notifications are prepended and re-emitted', () async {
      final repo = FakeNotificationsRepository();
      final provider = buildNotificationsProvider(repository: repo);
      await provider.start('cand-1');

      final received = <AppNotification>[];
      final sub = provider.incoming.listen(received.add);

      repo.push(build('n-live', type: NotificationTypes.interviewScheduled));
      repo.push(build('other', userId: 'cand-2'));
      await Future<void>.delayed(Duration.zero);

      expect(provider.items.map((n) => n.id), ['n-live']);
      expect(received.map((n) => n.id), ['n-live']);
      expect(provider.unreadCount, 1);

      await sub.cancel();
      provider.dispose();
    });

    test('Marks notifications as read and rolls back on failure', () async {
      final repo = FakeNotificationsRepository(
        initial: [build('n1'), build('n2')],
      );
      final provider = buildNotificationsProvider(repository: repo);
      await provider.start('cand-1');

      await provider.markAsRead('n1');
      expect(repo.markedIds, ['n1']);
      expect(provider.unreadCount, 1);

      repo.shouldThrow = true;
      await provider.markAllAsRead();
      expect(provider.unreadCount, 1);
      expect(provider.error, isNotNull);

      repo.shouldThrow = false;
      await provider.markAllAsRead();
      expect(repo.markAllCalled, isTrue);
      expect(provider.unreadCount, 0);
      provider.dispose();
    });

    test('Stopping clears the state of the previous user', () async {
      final repo = FakeNotificationsRepository(initial: [build('n1')]);
      final provider = buildNotificationsProvider(repository: repo);
      await provider.start('cand-1');
      await provider.stop();

      expect(provider.items, isEmpty);
      expect(provider.userId, isNull);
      provider.dispose();
    });
  });

  group('#54 Notification widgets', () {
    late FakeNotificationsRepository repo;
    late NotificationsProvider provider;

    setUp(() {
      repo = FakeNotificationsRepository(
        initial: [
          build('n1'),
          build(
            'n2',
            type: NotificationTypes.applicationStatus,
            title: 'Tu postulación cambió de estado',
            read: true,
          ),
        ],
      );
      provider = buildNotificationsProvider(repository: repo);
    });

    Widget wrap(Widget home) {
      return ChangeNotifierProvider<NotificationsProvider>.value(
        value: provider,
        child: MaterialApp(
          home: home,
          routes: {'/notifications': (_) => const NotificationsScreen()},
        ),
      );
    }

    testWidgets('Scope starts the subscription and alerts in real time', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const NotificationsScope(
            userId: 'cand-1',
            child: Scaffold(body: Center(child: NotificationsBell())),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);

      repo.push(
        build(
          'n3',
          type: NotificationTypes.interviewScheduled,
          title: 'Entrevista agendada',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.byKey(const Key('incoming_notification_alert')),
        findsOneWidget,
      );
      expect(find.text('Entrevista agendada'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('Notifications screen lists and marks everything as read', (
      tester,
    ) async {
      await provider.start('cand-1');
      await tester.pumpWidget(wrap(const NotificationsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('¡Tienes un nuevo match!'), findsOneWidget);
      expect(find.text('Tu postulación cambió de estado'), findsOneWidget);
      expect(find.byKey(const Key('notification_unread_dot')), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_mark_all_read')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('notification_unread_dot')), findsNothing);
      expect(find.byKey(const Key('btn_mark_all_read')), findsNothing);
    });

    testWidgets('Shows an empty state when there are no notifications', (
      tester,
    ) async {
      provider = buildNotificationsProvider(
        repository: FakeNotificationsRepository(),
      );
      await provider.start('cand-1');
      await tester.pumpWidget(wrap(const NotificationsScreen()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('notifications_empty')), findsOneWidget);
    });
  });
}
