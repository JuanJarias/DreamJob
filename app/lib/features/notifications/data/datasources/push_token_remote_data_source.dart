import 'package:supabase_flutter/supabase_flutter.dart';

/// Stores push tokens in Supabase through RPCs, so a token always belongs to
/// the account currently signed in on the device.
abstract class PushTokenRemoteDataSource {
  Future<void> saveToken({required String token, required String platform});

  Future<void> removeToken(String token);
}

class PushTokenRemoteDataSourceImpl implements PushTokenRemoteDataSource {
  PushTokenRemoteDataSourceImpl({SupabaseClient? client})
    : _providedClient = client;

  final SupabaseClient? _providedClient;

  SupabaseClient get _client => _providedClient ?? Supabase.instance.client;

  @override
  Future<void> saveToken({
    required String token,
    required String platform,
  }) async {
    await _client.rpc(
      'registrar_dispositivo_push',
      params: {'p_token': token, 'p_plataforma': platform},
    );
  }

  @override
  Future<void> removeToken(String token) async {
    await _client.rpc('eliminar_dispositivo_push', params: {'p_token': token});
  }
}
