import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthState, User;
import '../../../../core/error/auth_error_mapper.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../domain/entities/profiles.dart';
import '../../../vacancies/domain/entities/technology.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
    : _repository = repository ?? SupabaseAuthRepository() {
    _authSubscription = _repository.authStateChanges.listen(
      _onAuthStateChange,
      onError: (Object _) {},
    );
    unawaited(_restoreSession());
  }

  final AuthRepository _repository;
  StreamSubscription<AuthState>? _authSubscription;
  GoogleSignupDraft? _pendingGoogleSignup;
  String? _googleAccessToken;
  bool _resolvingGoogleUser = false;
  bool _awaitingGoogleRedirect = false;

  bool _loading = true;
  String? _error;
  UserRole? _role;
  CandidateProfile? _candidate;
  RecruiterProfile? _recruiter;

  bool get loading => _loading;
  String? get error => _error;
  UserRole? get role => _role;
  CandidateProfile? get candidate => _candidate;
  RecruiterProfile? get recruiter => _recruiter;
  bool get isAuthenticated => _role != null;

  /// Google account that still needs city and birth date to become a
  /// candidate (#51).
  GoogleSignupDraft? get pendingGoogleSignup => _pendingGoogleSignup;

  /// OAuth token returned by Google, used to read verification codes in
  /// Gmail. Google does not refresh it through Supabase, so it lives in memory.
  String? get googleAccessToken => _googleAccessToken;

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<void> _restoreSession() async {
    final session = _repository.currentSession;
    if (session == null) {
      _loading = false;
      notifyListeners();
      return;
    }

    _captureGoogleToken(session.providerToken);

    try {
      if (_isGoogleUserWithoutRole(session.user)) {
        await _resolveGoogleUser(session.user);
      } else {
        final role = _rolDesdeMetadata(session.user.userMetadata);
        await _cargarPerfil(role, session.user.id);
      }
    } catch (error) {
      // Un fallo de red al cargar el perfil no debe borrar la sesión persistida.
      _error = AuthErrorMapper.map(error);
      _role = null;
      _candidate = null;
      _recruiter = null;
    }

    _loading = false;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      _error = 'Completa todos los campos obligatorios';
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _repository.signIn(
        email: normalizedEmail,
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw Exception('No se pudo iniciar sesión');
      }
      final role = _rolDesdeMetadata(user.userMetadata);
      await _cargarPerfil(role, user.id);
      _loading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = AuthErrorMapper.map(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUpCandidate({
    required String nombre,
    required String email,
    required String password,
    required String ciudad,
    required DateTime fechaNacimiento,
    String? resumenPerfil,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (nombre.trim().isEmpty ||
        normalizedEmail.isEmpty ||
        password.isEmpty ||
        ciudad.trim().isEmpty) {
      _error = 'Completa todos los campos obligatorios';
      notifyListeners();
      return false;
    }
    if (password.length < 8) {
      _error = 'La contraseña debe tener al menos 8 caracteres';
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _repository.signUp(
        email: normalizedEmail,
        password: password,
        data: {'role': UserRole.candidato.name},
      );
      final user = response.user;
      if (user == null) {
        throw Exception('No se pudo crear la cuenta');
      }

      final trimmedResumen = resumenPerfil?.trim();
      final profile = CandidateProfile(
        id: user.id,
        nombre: nombre.trim(),
        email: normalizedEmail,
        ciudad: ciudad.trim(),
        fechaNacimiento: fechaNacimiento,
        resumenPerfil: (trimmedResumen == null || trimmedResumen.isEmpty)
            ? null
            : trimmedResumen,
      );
      await _repository.crearUsuario(profile.toMap());

      _role = UserRole.candidato;
      _candidate = profile;
      _recruiter = null;
      _loading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = AuthErrorMapper.map(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUpRecruiter({
    required String nombre,
    required String email,
    required String password,
    required String empresaNombre,
    required String empresaDescripcion,
    required String empresaMonograma,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (nombre.trim().isEmpty ||
        normalizedEmail.isEmpty ||
        password.isEmpty ||
        empresaNombre.trim().isEmpty ||
        empresaDescripcion.trim().isEmpty ||
        empresaMonograma.trim().isEmpty) {
      _error = 'Completa todos los campos obligatorios';
      notifyListeners();
      return false;
    }
    if (password.length < 8) {
      _error = 'La contraseña debe tener al menos 8 caracteres';
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _repository.signUp(
        email: normalizedEmail,
        password: password,
        data: {'role': UserRole.reclutador.name},
      );
      final user = response.user;
      if (user == null) {
        throw Exception('No se pudo crear la cuenta');
      }

      await _repository.registrarReclutador(
        nombre: nombre.trim(),
        email: normalizedEmail,
        empresaNombre: empresaNombre.trim(),
        empresaDescripcion: empresaDescripcion.trim(),
        empresaMonograma: empresaMonograma.trim().toUpperCase(),
      );

      await _cargarPerfil(UserRole.reclutador, user.id);
      _loading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = AuthErrorMapper.map(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateCandidateProfile({
    required String nombre,
    required String ciudad,
    String? resumenPerfil,
  }) async {
    final current = _candidate;
    if (current == null) {
      _error = 'No se encontró el perfil de candidato';
      notifyListeners();
      return false;
    }

    final trimmedNombre = nombre.trim();
    final trimmedCiudad = ciudad.trim();
    final trimmedResumen = resumenPerfil?.trim();

    if (trimmedNombre.isEmpty || trimmedCiudad.isEmpty) {
      _error = 'Completa todos los campos obligatorios';
      notifyListeners();
      return false;
    }

    if (trimmedResumen != null && trimmedResumen.length > 280) {
      _error = 'El resumen profesional no puede superar los 280 caracteres';
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final sanitizedResumen =
          (trimmedResumen == null || trimmedResumen.isEmpty)
              ? null
              : trimmedResumen;

      await _repository.actualizarUsuario(
        id: current.id,
        datos: {
          'nombre': trimmedNombre,
          'ciudad': trimmedCiudad,
          'resumen_perfil': sanitizedResumen,
        },
      );

      _candidate = current.copyWith(
        nombre: trimmedNombre,
        ciudad: trimmedCiudad,
        resumenPerfil: sanitizedResumen,
      );
      _loading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = AuthErrorMapper.map(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateCandidatePreferences({
    required String modalidadPreferida,
    int? salarioMinimo,
    required String seniority,
    required List<Technology> tecnologias,
  }) async {
    final current = _candidate;
    if (current == null) {
      _error = 'No se encontró el perfil de candidato';
      notifyListeners();
      return false;
    }

    if (tecnologias.isEmpty) {
      _error = 'Debes seleccionar al menos una tecnología';
      notifyListeners();
      return false;
    }

    if (salarioMinimo != null && salarioMinimo < 0) {
      _error = 'Ingresa un salario mínimo válido';
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.actualizarPreferenciasCandidato(
        id: current.id,
        modalidadPreferida: modalidadPreferida,
        salarioMinimo: salarioMinimo,
        seniority: seniority,
        tecnologiaIds: tecnologias.map((t) => t.id).toList(),
      );

      _candidate = current.copyWith(
        modalidadPreferida: modalidadPreferida,
        salarioMinimo: salarioMinimo,
        clearSalarioMinimo: salarioMinimo == null,
        seniority: seniority,
        tecnologias: List<Technology>.from(tecnologias),
      );
      _loading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = AuthErrorMapper.map(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateRecruiterProfile({
    required String nombre,
    required String empresaNombre,
    required String empresaDescripcion,
    required String empresaMonograma,
  }) async {
    final current = _recruiter;
    if (current == null) {
      _error = 'No se encontró el perfil de reclutador';
      notifyListeners();
      return false;
    }

    final trimmedNombre = nombre.trim();
    final trimmedEmpresaNombre = empresaNombre.trim();
    final trimmedEmpresaDesc = empresaDescripcion.trim();
    final trimmedMonograma = empresaMonograma.trim().toUpperCase();

    if (trimmedNombre.isEmpty ||
        trimmedEmpresaNombre.isEmpty ||
        trimmedEmpresaDesc.isEmpty ||
        trimmedMonograma.isEmpty) {
      _error = 'Completa todos los campos obligatorios';
      notifyListeners();
      return false;
    }

    if (trimmedEmpresaDesc.length > 280) {
      _error =
          'La descripción de la empresa no puede superar los 280 caracteres';
      notifyListeners();
      return false;
    }

    if (trimmedMonograma.isEmpty ||
        trimmedMonograma.length > 3 ||
        !RegExp(r'^[A-ZÁÉÍÓÚÑ]+$').hasMatch(trimmedMonograma)) {
      _error = 'El monograma debe tener entre 1 y 3 letras';
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.actualizarReclutadorYEmpresa(
        reclutadorId: current.id,
        nombre: trimmedNombre,
        empresaId: current.empresa.id,
        empresaNombre: trimmedEmpresaNombre,
        empresaDescripcion: trimmedEmpresaDesc,
        empresaMonograma: trimmedMonograma,
      );

      _recruiter = RecruiterProfile(
        id: current.id,
        nombre: trimmedNombre,
        email: current.email,
        empresa: CompanyProfile(
          id: current.empresa.id,
          nombre: trimmedEmpresaNombre,
          descripcion: trimmedEmpresaDesc,
          monograma: trimmedMonograma,
        ),
      );
      _loading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = AuthErrorMapper.map(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    _error = null;
    notifyListeners();
    try {
      _awaitingGoogleRedirect = true;
      await _repository.signInWithGoogle();
      return true;
    } catch (error) {
      _awaitingGoogleRedirect = false;
      _error = AuthErrorMapper.map(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> connectGoogleAccount() async {
    _error = null;
    notifyListeners();
    try {
      await _repository.connectGoogleAccount();
      return true;
    } catch (error) {
      _error = AuthErrorMapper.map(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> completeGoogleSignup({
    required String ciudad,
    required DateTime fechaNacimiento,
    String? resumenPerfil,
  }) async {
    final draft = _pendingGoogleSignup;
    if (draft == null) {
      _error = 'No encontramos la cuenta de Google a completar';
      notifyListeners();
      return false;
    }
    final trimmedCiudad = ciudad.trim();
    final trimmedResumen = resumenPerfil?.trim();
    if (trimmedCiudad.isEmpty) {
      _error = 'Completa todos los campos obligatorios';
      notifyListeners();
      return false;
    }
    if (trimmedResumen != null && trimmedResumen.length > 280) {
      _error = 'El resumen profesional no puede superar los 280 caracteres';
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final profile = CandidateProfile(
        id: draft.userId,
        nombre: draft.nombre,
        email: draft.email,
        ciudad: trimmedCiudad,
        fechaNacimiento: fechaNacimiento,
        resumenPerfil: (trimmedResumen == null || trimmedResumen.isEmpty)
            ? null
            : trimmedResumen,
      );
      await _repository.crearUsuario(profile.toMap());
      await _repository.saveRoleMetadata(UserRole.candidato.name);

      _role = UserRole.candidato;
      _candidate = profile;
      _recruiter = null;
      _pendingGoogleSignup = null;
      _loading = false;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = AuthErrorMapper.map(error);
      notifyListeners();
      return false;
    }
  }

  Future<void> cancelGoogleSignup() async {
    _pendingGoogleSignup = null;
    await signOut();
  }

  void _onAuthStateChange(AuthState state) {
    final session = state.session;
    if (session == null) return;
    if (_captureGoogleToken(session.providerToken)) {
      notifyListeners();
    }
    if (state.event != AuthChangeEvent.signedIn) return;
    if (_role != null || _resolvingGoogleUser) return;
    // Password sign-ins load their own profile, so only the Google redirect
    // (or a Google account that has no role yet) is handled here.
    if (!_awaitingGoogleRedirect && !_isGoogleUserWithoutRole(session.user)) {
      return;
    }
    _awaitingGoogleRedirect = false;
    unawaited(_completeGoogleSignIn(session.user));
  }

  Future<void> _completeGoogleSignIn(User user) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      if (_isGoogleUserWithoutRole(user)) {
        await _resolveGoogleUser(user);
      } else {
        await _cargarPerfil(_rolDesdeMetadata(user.userMetadata), user.id);
      }
    } catch (error) {
      _error = AuthErrorMapper.map(error);
    }
    _loading = false;
    notifyListeners();
  }

  /// A Google account without a role is either a returning candidate or a new
  /// one that still has to fill in the mandatory profile fields.
  Future<void> _resolveGoogleUser(User user) async {
    _resolvingGoogleUser = true;
    try {
      final existing = await _repository.fetchCandidateIfExists(user.id);
      if (existing != null) {
        await _repository.saveRoleMetadata(UserRole.candidato.name);
        _candidate = CandidateProfile.fromMap(existing);
        _recruiter = null;
        _role = UserRole.candidato;
        return;
      }
      final metadata = user.userMetadata ?? const <String, dynamic>{};
      final email = (user.email ?? metadata['email'] as String? ?? '')
          .trim()
          .toLowerCase();
      final nombre =
          (metadata['full_name'] ?? metadata['name']) as String? ?? email;
      _pendingGoogleSignup = GoogleSignupDraft(
        userId: user.id,
        email: email,
        nombre: nombre.trim(),
      );
    } finally {
      _resolvingGoogleUser = false;
    }
  }

  bool _captureGoogleToken(String? token) {
    if (token == null || token.isEmpty || token == _googleAccessToken) {
      return false;
    }
    _googleAccessToken = token;
    return true;
  }

  bool _isGoogleUser(User user) {
    final provider = user.appMetadata['provider'];
    final providers = user.appMetadata['providers'];
    return provider == 'google' ||
        (providers is List && providers.contains('google'));
  }

  bool _isGoogleUserWithoutRole(User user) {
    return _isGoogleUser(user) && user.userMetadata?['role'] == null;
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> signOut() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.signOut();
      _role = null;
      _candidate = null;
      _recruiter = null;
      _pendingGoogleSignup = null;
      _googleAccessToken = null;
    } catch (error) {
      _error = AuthErrorMapper.map(error);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _cargarPerfil(UserRole role, String userId) async {
    if (role == UserRole.candidato) {
      final datos = await _repository.obtenerUsuario(userId);
      _candidate = CandidateProfile.fromMap(datos);
      _recruiter = null;
    } else {
      final datos = await _repository.obtenerReclutadorConEmpresa(userId);
      _recruiter = RecruiterProfile.fromMap(datos);
      _candidate = null;
    }
    _role = role;
  }

  UserRole _rolDesdeMetadata(Map<String, dynamic>? metadata) {
    final valor = metadata?['role'] as String?;
    if (valor == null) {
      throw Exception('El usuario no tiene un rol asignado');
    }
    return UserRole.values.byName(valor);
  }
}

class GoogleSignupDraft {
  final String userId;
  final String email;
  final String nombre;

  const GoogleSignupDraft({
    required this.userId,
    required this.email,
    required this.nombre,
  });
}
