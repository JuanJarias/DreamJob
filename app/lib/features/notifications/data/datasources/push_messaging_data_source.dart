import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Talks to Firebase Cloud Messaging on the device.
abstract class PushMessagingDataSource {
  /// Push token of this device, or null when push is unavailable or the
  /// user denied the permission.
  Future<String?> requestToken();

  /// Token already issued to this device, without asking for permission.
  Future<String?> currentToken();

  Future<void> deleteToken();

  Stream<String> get tokenRefreshes;

  String get platform;
}

// firebase_messaging 17 deprecates FCM tokens in favor of register() and
// Firebase Installation IDs. The send-push function still targets classic
// registration tokens through FCM HTTP v1, so this keeps the token API until
// the server side moves to installation IDs.
// ignore_for_file: deprecated_member_use

class PushMessagingDataSourceImpl implements PushMessagingDataSource {
  bool get _available => Firebase.apps.isNotEmpty;

  @override
  Future<String?> requestToken() async {
    if (!_available) return null;
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return null;
    }
    return messaging.getToken();
  }

  @override
  Future<String?> currentToken() async {
    if (!_available) return null;
    return FirebaseMessaging.instance.getToken();
  }

  @override
  Future<void> deleteToken() async {
    if (!_available) return;
    await FirebaseMessaging.instance.deleteToken();
  }

  @override
  Stream<String> get tokenRefreshes => _available
      ? FirebaseMessaging.instance.onTokenRefresh
      : const Stream.empty();

  @override
  String get platform => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    _ when kIsWeb => 'web',
    _ => 'android',
  };
}
