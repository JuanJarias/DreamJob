import 'package:dreamjob/features/notifications/data/datasources/push_messaging_data_source.dart';
import 'package:dreamjob/features/notifications/data/datasources/push_token_remote_data_source.dart';

/// Device without push by default; give it a token to simulate FCM.
class FakePushMessagingDataSource implements PushMessagingDataSource {
  FakePushMessagingDataSource({this.token});

  String? token;
  bool deleted = false;

  @override
  Future<String?> requestToken() async => token;

  @override
  Future<String?> currentToken() async => token;

  @override
  Future<void> deleteToken() async {
    deleted = true;
  }

  @override
  Stream<String> get tokenRefreshes => const Stream.empty();

  @override
  String get platform => 'android';
}

class FakePushTokenRemoteDataSource implements PushTokenRemoteDataSource {
  final Map<String, String> saved = {};

  @override
  Future<void> saveToken({
    required String token,
    required String platform,
  }) async {
    saved[token] = platform;
  }

  @override
  Future<void> removeToken(String token) async {
    saved.remove(token);
  }
}
