import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Deep link that brings the user back to the app after the Google consent
/// screen. It must also be added to the Supabase redirect allow list.
const String googleOAuthRedirect = 'co.dreamjob.app://login-callback';

/// Scopes requested to Google: basic profile plus read-only Gmail access to
/// find verification codes (#51).
const String googleOAuthScopes =
    'openid email profile https://www.googleapis.com/auth/gmail.readonly';

abstract class AuthRemoteDataSource {
  Session? get currentSession;

  Stream<AuthState> get authStateChanges;

  /// Opens the Google consent screen. The session arrives later through
  /// [authStateChanges] once the app receives the redirect.
  Future<void> signInWithGoogle();

  /// Links Google to the signed-in account so Gmail can be read without
  /// changing the DreamJob account.
  Future<void> connectGoogleAccount();

  Future<Map<String, dynamic>?> fetchCandidateIfExists(String id);

  Future<void> saveRoleMetadata(String role);

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> data,
  });

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();

  Future<void> crearUsuario(Map<String, dynamic> datos);

  Future<Map<String, dynamic>> obtenerUsuario(String id);

  Future<void> registrarReclutador({
    required String nombre,
    required String email,
    required String empresaNombre,
    required String empresaDescripcion,
    required String empresaMonograma,
  });

  Future<Map<String, dynamic>> obtenerReclutadorConEmpresa(String id);

  Future<void> actualizarUsuario({
    required String id,
    required Map<String, dynamic> datos,
  });

  Future<void> actualizarPreferenciasCandidato({
    required String id,
    required String modalidadPreferida,
    int? salarioMinimo,
    required String seniority,
    required List<String> tecnologiaIds,
  });

  Future<void> actualizarReclutadorYEmpresa({
    required String reclutadorId,
    required String nombre,
    required String empresaId,
    required String empresaNombre,
    required String empresaDescripcion,
    required String empresaMonograma,
  });
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl({SupabaseClient? client})
    : _providedClient = client;

  final SupabaseClient? _providedClient;

  SupabaseClient get _client => _providedClient ?? Supabase.instance.client;

  @override
  Session? get currentSession => _client.auth.currentSession;

  @override
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  String? get _redirect => kIsWeb ? null : googleOAuthRedirect;

  static const Map<String, String> _googleQueryParams = {
    'access_type': 'offline',
    'prompt': 'consent',
  };

  @override
  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: _redirect,
      scopes: googleOAuthScopes,
      queryParams: _googleQueryParams,
    );
  }

  @override
  Future<void> connectGoogleAccount() async {
    final identities = _client.auth.currentUser?.identities ?? const [];
    final hasGoogle = identities.any((i) => i.provider == 'google');
    if (hasGoogle) {
      // Already linked: signing in again only refreshes the Google token.
      await signInWithGoogle();
      return;
    }
    await _client.auth.linkIdentity(
      OAuthProvider.google,
      redirectTo: _redirect,
      scopes: googleOAuthScopes,
      queryParams: _googleQueryParams,
    );
  }

  @override
  Future<Map<String, dynamic>?> fetchCandidateIfExists(String id) {
    return _client
        .from('usuarios')
        .select('*, usuario_tecnologias(tecnologias(*))')
        .eq('id', id)
        .maybeSingle();
  }

  @override
  Future<void> saveRoleMetadata(String role) async {
    await _client.auth.updateUser(UserAttributes(data: {'role': role}));
  }

  @override
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> data,
  }) {
    return _client.auth.signUp(email: email, password: password, data: data);
  }

  @override
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<void> crearUsuario(Map<String, dynamic> datos) async {
    await _client.from('usuarios').insert(datos);
  }

  @override
  Future<Map<String, dynamic>> obtenerUsuario(String id) {
    return _client
        .from('usuarios')
        .select('*, usuario_tecnologias(tecnologias(*))')
        .eq('id', id)
        .single();
  }

  @override
  Future<void> registrarReclutador({
    required String nombre,
    required String email,
    required String empresaNombre,
    required String empresaDescripcion,
    required String empresaMonograma,
  }) async {
    await _client.rpc(
      'registrar_reclutador',
      params: {
        'p_nombre': nombre,
        'p_email': email,
        'p_empresa_nombre': empresaNombre,
        'p_empresa_descripcion': empresaDescripcion,
        'p_empresa_monograma': empresaMonograma,
      },
    );
  }

  @override
  Future<Map<String, dynamic>> obtenerReclutadorConEmpresa(String id) {
    return _client
        .from('reclutadores')
        .select(
          'id, nombre, email, empresa_id, empresas(id, nombre, descripcion, monograma)',
        )
        .eq('id', id)
        .single();
  }

  @override
  Future<void> actualizarUsuario({
    required String id,
    required Map<String, dynamic> datos,
  }) async {
    await _client.from('usuarios').update(datos).eq('id', id);
  }

  @override
  Future<void> actualizarPreferenciasCandidato({
    required String id,
    required String modalidadPreferida,
    int? salarioMinimo,
    required String seniority,
    required List<String> tecnologiaIds,
  }) async {
    await _client
        .from('usuarios')
        .update({
          'modalidad_preferida': modalidadPreferida,
          'salario_minimo': salarioMinimo,
          'seniority': seniority,
        })
        .eq('id', id);

    await _client.from('usuario_tecnologias').delete().eq('usuario_id', id);

    if (tecnologiaIds.isNotEmpty) {
      final relaciones = tecnologiaIds
          .map((tid) => {'usuario_id': id, 'tecnologia_id': tid})
          .toList();
      await _client.from('usuario_tecnologias').insert(relaciones);
    }
  }

  @override
  Future<void> actualizarReclutadorYEmpresa({
    required String reclutadorId,
    required String nombre,
    required String empresaId,
    required String empresaNombre,
    required String empresaDescripcion,
    required String empresaMonograma,
  }) async {
    await _client
        .from('reclutadores')
        .update({'nombre': nombre})
        .eq('id', reclutadorId);

    await _client
        .from('empresas')
        .update({
          'nombre': empresaNombre,
          'descripcion': empresaDescripcion,
          'monograma': empresaMonograma,
        })
        .eq('id', empresaId);
  }
}
