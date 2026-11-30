import 'package:dreamjob/features/auth/domain/repositories/auth_repository.dart';
import 'package:dreamjob/features/auth/domain/usecases/sign_out_usecase.dart';
import 'package:dreamjob/features/notifications/data/repositories/push_repository_impl.dart';
import 'package:dreamjob/features/notifications/domain/repositories/push_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fakes/fake_notifications_repository.dart';
import 'fakes/fake_push.dart';
import 'helpers/providers.dart';

class _RecordingAuthRepository implements AuthRepository {
  _RecordingAuthRepository(this.events);

  final List<String> events;

  @override
  Future<void> signOut() async => events.add('sign_out');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingPush implements PushRepository {
  _RecordingPush(this.events, {this.fail = false});

  final List<String> events;
  final bool fail;

  @override
  Future<void> registerDevice() async => events.add('register');

  @override
  Future<void> unregisterDevice() async {
    events.add('unregister');
    if (fail) throw Exception('offline');
  }
}

void main() {
  group('#54 Push device registration', () {
    test('Links the device token to the signed-in user', () async {
      final messaging = FakePushMessagingDataSource(token: 'fcm-token-1');
      final remote = FakePushTokenRemoteDataSource();
      final push = PushRepositoryImpl(messaging, remote);

      await push.registerDevice();
      expect(remote.saved, {'fcm-token-1': 'android'});

      await push.unregisterDevice();
      expect(remote.saved, isEmpty);
      expect(messaging.deleted, isTrue);
    });

    test('Does nothing when the device has no push token', () async {
      final remote = FakePushTokenRemoteDataSource();
      final push = PushRepositoryImpl(FakePushMessagingDataSource(), remote);

      await push.registerDevice();
      await push.unregisterDevice();
      expect(remote.saved, isEmpty);
    });

    test('Starting the notifications registers the device', () async {
      final remote = FakePushTokenRemoteDataSource();
      final provider = buildNotificationsProvider(
        repository: FakeNotificationsRepository(),
        push: buildFakePush(
          messaging: FakePushMessagingDataSource(token: 'fcm-token-2'),
          remote: remote,
        ),
      );

      await provider.start('cand-1');
      await Future<void>.delayed(Duration.zero);
      expect(remote.saved.keys, ['fcm-token-2']);
      await provider.stop();
    });
  });

  group('#54 Sign out', () {
    test('Unlinks the phone before closing the session', () async {
      final events = <String>[];
      await SignOutUseCase(
        _RecordingAuthRepository(events),
        _RecordingPush(events),
      )();
      expect(events, ['unregister', 'sign_out']);
    });

    test('Still signs out when the phone cannot be unlinked', () async {
      final events = <String>[];
      await SignOutUseCase(
        _RecordingAuthRepository(events),
        _RecordingPush(events, fail: true),
      )();
      expect(events, ['unregister', 'sign_out']);
    });
  });
}
