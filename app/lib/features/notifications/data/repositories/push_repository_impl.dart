import 'dart:async';

import '../../../../core/error/guard.dart';
import '../../../../core/error/supabase_error_mapper.dart';
import '../../domain/repositories/push_repository.dart';
import '../datasources/push_messaging_data_source.dart';
import '../datasources/push_token_remote_data_source.dart';

class PushRepositoryImpl implements PushRepository {
  PushRepositoryImpl(this._messaging, this._remote);

  final PushMessagingDataSource _messaging;
  final PushTokenRemoteDataSource _remote;

  String? _currentToken;
  StreamSubscription<String>? _refreshes;

  @override
  Future<void> registerDevice() {
    return guardFailure(() async {
      final token = await _messaging.requestToken();
      if (token == null) return;
      await _remote.saveToken(token: token, platform: _messaging.platform);
      _currentToken = token;
      await _refreshes?.cancel();
      _refreshes = _messaging.tokenRefreshes.listen((fresh) async {
        _currentToken = fresh;
        try {
          await _remote.saveToken(token: fresh, platform: _messaging.platform);
        } catch (_) {
          // The next sign-in registers the token again.
        }
      });
    }, SupabaseErrorMapper.describe);
  }

  @override
  Future<void> unregisterDevice() {
    return guardFailure(() async {
      await _refreshes?.cancel();
      _refreshes = null;
      final token = _currentToken ?? await _messaging.currentToken();
      _currentToken = null;
      if (token == null) return;
      await _remote.removeToken(token);
      await _messaging.deleteToken();
    }, SupabaseErrorMapper.describe);
  }
}
