import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../domain/entities/profiles.dart';
import '../../../vacancies/domain/entities/technology.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/usecases/get_current_session_usecase.dart';
import '../../domain/usecases/watch_auth_changes_usecase.dart';
import '../../domain/usecases/sign_in_usecase.dart';
import '../../domain/usecases/sign_up_usecase.dart';
import '../../domain/usecases/sign_out_usecase.dart';
import '../../domain/usecases/sign_in_with_google_usecase.dart';
import '../../domain/usecases/connect_google_account_usecase.dart';
import '../../domain/usecases/find_candidate_profile_usecase.dart';
import '../../domain/usecases/save_user_role_usecase.dart';
import '../../domain/usecases/create_candidate_profile_usecase.dart';
import '../../domain/usecases/get_candidate_profile_usecase.dart';
import '../../domain/usecases/get_recruiter_profile_usecase.dart';
import '../../domain/usecases/register_recruiter_usecase.dart';
import '../../domain/usecases/update_candidate_profile_usecase.dart';
import '../../domain/usecases/update_candidate_preferences_usecase.dart';
import '../../domain/usecases/update_recruiter_profile_usecase.dart';

const String _unexpectedError = 'Ocurrió un error inesperado, intenta de nuevo';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this._getCurrentSession,
    required this._watchAuthChanges,
    required this._signIn,
    required this._signUp,
    required this._signOut,
    required this._signInWithGoogle,
    required this._connectGoogleAccount,
    required this._findCandidateProfile,
    required this._saveUserRole,
    required this._createCandidateProfile,
    required this._getCandidateProfile,
    required this._getRecruiterProfile,
    required this._registerRecruiter,
    required this._updateCandidateProfile,
    required this._updateCandidatePreferences,
    required this._updateRecruiterProfile,
  }) {
    _authSubscription = _watchAuthChanges().listen(
      _onAuthStateChange,
      onError: (Object _) {},
    );
    unawaited(_restoreSession());
  }

  final GetCurrentSessionUseCase _getCurrentSession;
  final WatchAuthChangesUseCase _watchAuthChanges;
  final SignInUseCase _signIn;
  final SignUpUseCase _signUp;
  final SignOutUseCase _signOut;
  final SignInWithGoogleUseCase _signInWithGoogle;
  final ConnectGoogleAccountUseCase _connectGoogleAccount;
  final FindCandidateProfileUseCase _findCandidateProfile;
  final SaveUserRoleUseCase _saveUserRole;
  final CreateCandidateProfileUseCase _createCandidateProfile;
  final GetCandidateProfileUseCase _getCandidateProfile;
  final GetRecruiterProfileUseCase _getRecruiterProfile;
  final RegisterRecruiterUseCase _registerRecruiter;
  final UpdateCandidateProfileUseCase _updateCandidateProfile;
  final UpdateCandidatePreferencesUseCase _updateCandidatePreferences;
  final UpdateRecruiterProfileUseCase _updateRecruiterProfile;
  StreamSubscription<AuthChange>? _authSubscription;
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
    final session = _getCurrentSession();
    if (session == null) {
      _loading = false;
      notifyListeners();
      return;
    }

    _captureGoogleToken(session.providerToken);

    try {
      if (session.user.isGoogleUserWithoutRole) {
        await _resolveGoogleUser(session.user);
      } else {
        final role = _roleOf(session.user);
        await _cargarPerfil(role, session.user.id);
      }
    } catch (error) {
      // Un fallo de red al cargar el perfil no debe borrar la sesión persistida.
      _error = failureMessage(error, fallback: _unexpectedError);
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
      final user = await _signIn(email: normalizedEmail, password: password);
      if (user == null) {
        throw Exception('No se pudo iniciar sesión');
      }
      final role = _roleOf(user);
      await _cargarPerfil(role, user.id);
      _loading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = failureMessage(error, fallback: _unexpectedError);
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
      final user = await _signUp(
        email: normalizedEmail,
        password: password,
        role: UserRole.candidato,
      );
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
      await _createCandidateProfile(profile);

      _role = UserRole.candidato;
      _candidate = profile;
      _recruiter = null;
      _loading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = failureMessage(error, fallback: _unexpectedError);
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
      final user = await _signUp(
        email: normalizedEmail,
        password: password,
        role: UserRole.reclutador,
      );
      if (user == null) {
        throw Exception('No se pudo crear la cuenta');
      }

      await _registerRecruiter(
        name: nombre.trim(),
        email: normalizedEmail,
        companyName: empresaNombre.trim(),
        companyDescription: empresaDescripcion.trim(),
        companyMonogram: empresaMonograma.trim().toUpperCase(),
      );

      await _cargarPerfil(UserRole.reclutador, user.id);
      _loading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = failureMessage(error, fallback: _unexpectedError);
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

      await _updateCandidateProfile(
        userId: current.id,
        name: trimmedNombre,
        city: trimmedCiudad,
        summary: sanitizedResumen,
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
      _error = failureMessage(error, fallback: _unexpectedError);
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
      await _updateCandidatePreferences(
        userId: current.id,
        preferredModality: modalidadPreferida,
        minimumSalary: salarioMinimo,
        seniority: seniority,
        technologyIds: tecnologias.map((t) => t.id).toList(),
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
      _error = failureMessage(error, fallback: _unexpectedError);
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
      await _updateRecruiterProfile(
        recruiterId: current.id,
        name: trimmedNombre,
        companyId: current.empresa.id,
        companyName: trimmedEmpresaNombre,
        companyDescription: trimmedEmpresaDesc,
        companyMonogram: trimmedMonograma,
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
      _error = failureMessage(error, fallback: _unexpectedError);
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    _error = null;
    notifyListeners();
    try {
      _awaitingGoogleRedirect = true;
      await _signInWithGoogle();
      return true;
    } catch (error) {
      _awaitingGoogleRedirect = false;
      _error = failureMessage(error, fallback: _unexpectedError);
      notifyListeners();
      return false;
    }
  }

  Future<bool> connectGoogleAccount() async {
    _error = null;
    notifyListeners();
    try {
      await _connectGoogleAccount();
      return true;
    } catch (error) {
      _error = failureMessage(error, fallback: _unexpectedError);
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
      await _createCandidateProfile(profile);
      await _saveUserRole(UserRole.candidato);

      _role = UserRole.candidato;
      _candidate = profile;
      _recruiter = null;
      _pendingGoogleSignup = null;
      _loading = false;
      notifyListeners();
      return true;
    } catch (error) {
      _loading = false;
      _error = failureMessage(error, fallback: _unexpectedError);
      notifyListeners();
      return false;
    }
  }

  Future<void> cancelGoogleSignup() async {
    _pendingGoogleSignup = null;
    await signOut();
  }

  void _onAuthStateChange(AuthChange change) {
    final session = change.session;
    if (session == null) return;
    if (_captureGoogleToken(session.providerToken)) {
      notifyListeners();
    }
    if (change.type != AuthChangeType.signedIn) return;
    if (_role != null || _resolvingGoogleUser) return;
    // Password sign-ins load their own profile, so only the Google redirect
    // (or a Google account that has no role yet) is handled here.
    if (!_awaitingGoogleRedirect && !session.user.isGoogleUserWithoutRole) {
      return;
    }
    _awaitingGoogleRedirect = false;
    unawaited(_completeGoogleSignIn(session.user));
  }

  Future<void> _completeGoogleSignIn(AuthUser user) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      if (user.isGoogleUserWithoutRole) {
        await _resolveGoogleUser(user);
      } else {
        await _cargarPerfil(_roleOf(user), user.id);
      }
    } catch (error) {
      _error = failureMessage(error, fallback: _unexpectedError);
    }
    _loading = false;
    notifyListeners();
  }

  /// A Google account without a role is either a returning candidate or a new
  /// one that still has to fill in the mandatory profile fields.
  Future<void> _resolveGoogleUser(AuthUser user) async {
    _resolvingGoogleUser = true;
    try {
      final existing = await _findCandidateProfile(user.id);
      if (existing != null) {
        await _saveUserRole(UserRole.candidato);
        _candidate = existing;
        _recruiter = null;
        _role = UserRole.candidato;
        return;
      }
      _pendingGoogleSignup = GoogleSignupDraft(
        userId: user.id,
        email: user.email,
        nombre: (user.fullName ?? user.email).trim(),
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
      await _signOut();
      _role = null;
      _candidate = null;
      _recruiter = null;
      _pendingGoogleSignup = null;
      _googleAccessToken = null;
    } catch (error) {
      _error = failureMessage(error, fallback: _unexpectedError);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _cargarPerfil(UserRole role, String userId) async {
    if (role == UserRole.candidato) {
      _candidate = await _getCandidateProfile(userId);
      _recruiter = null;
    } else {
      _recruiter = await _getRecruiterProfile(userId);
      _candidate = null;
    }
    _role = role;
  }

  UserRole _roleOf(AuthUser user) {
    final value = user.role;
    if (value == null) {
      throw Exception('El usuario no tiene un rol asignado');
    }
    return UserRole.values.byName(value);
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
