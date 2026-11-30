import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthState, Session, User;
import '../../../../core/error/auth_error_mapper.dart';
import '../../../../core/error/guard.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/profiles.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/profiles_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dataSource);

  final AuthRemoteDataSource _dataSource;

  @override
  AuthSession? getCurrentSession() => _toSession(_dataSource.currentSession);

  @override
  Stream<AuthChange> watchAuthChanges() {
    return guardFailureStream(
      _dataSource.authStateChanges.map(_toChange),
      AuthErrorMapper.describe,
    );
  }

  @override
  Future<AuthUser?> signIn({required String email, required String password}) {
    return guardFailure(() async {
      final response = await _dataSource.signIn(
        email: email,
        password: password,
      );
      return _toUser(response.user);
    }, AuthErrorMapper.describe);
  }

  @override
  Future<AuthUser?> signUp({
    required String email,
    required String password,
    required UserRole role,
  }) {
    return guardFailure(() async {
      final response = await _dataSource.signUp(
        email: email,
        password: password,
        data: {'role': role.name},
      );
      return _toUser(response.user);
    }, AuthErrorMapper.describe);
  }

  @override
  Future<void> signOut() {
    return guardFailure(_dataSource.signOut, AuthErrorMapper.describe);
  }

  @override
  Future<void> signInWithGoogle() {
    return guardFailure(_dataSource.signInWithGoogle, AuthErrorMapper.describe);
  }

  @override
  Future<void> connectGoogleAccount() {
    return guardFailure(
      _dataSource.connectGoogleAccount,
      AuthErrorMapper.describe,
    );
  }

  @override
  Future<CandidateProfile?> findCandidateProfile(String userId) {
    return guardFailure(() async {
      final row = await _dataSource.fetchCandidateIfExists(userId);
      return row == null ? null : CandidateProfileModel.fromMap(row);
    }, AuthErrorMapper.describe);
  }

  @override
  Future<void> saveUserRole(UserRole role) {
    return guardFailure(
      () => _dataSource.saveRoleMetadata(role.name),
      AuthErrorMapper.describe,
    );
  }

  @override
  Future<void> createCandidateProfile(CandidateProfile profile) {
    return guardFailure(
      () => _dataSource.crearUsuario(profile.toMap()),
      AuthErrorMapper.describe,
    );
  }

  @override
  Future<CandidateProfile> getCandidateProfile(String userId) {
    return guardFailure(() async {
      return CandidateProfileModel.fromMap(
        await _dataSource.obtenerUsuario(userId),
      );
    }, AuthErrorMapper.describe);
  }

  @override
  Future<RecruiterProfile> getRecruiterProfile(String userId) {
    return guardFailure(() async {
      return RecruiterProfileModel.fromMap(
        await _dataSource.obtenerReclutadorConEmpresa(userId),
      );
    }, AuthErrorMapper.describe);
  }

  @override
  Future<void> registerRecruiter({
    required String name,
    required String email,
    required String companyName,
    required String companyDescription,
    required String companyMonogram,
  }) {
    return guardFailure(
      () => _dataSource.registrarReclutador(
        nombre: name,
        email: email,
        empresaNombre: companyName,
        empresaDescripcion: companyDescription,
        empresaMonograma: companyMonogram,
      ),
      AuthErrorMapper.describe,
    );
  }

  @override
  Future<void> updateCandidateProfile({
    required String userId,
    required String name,
    required String city,
    String? summary,
  }) {
    return guardFailure(
      () => _dataSource.actualizarUsuario(
        id: userId,
        datos: {'nombre': name, 'ciudad': city, 'resumen_perfil': summary},
      ),
      AuthErrorMapper.describe,
    );
  }

  @override
  Future<void> updateCandidatePreferences({
    required String userId,
    required String preferredModality,
    int? minimumSalary,
    required String seniority,
    required List<String> technologyIds,
  }) {
    return guardFailure(
      () => _dataSource.actualizarPreferenciasCandidato(
        id: userId,
        modalidadPreferida: preferredModality,
        salarioMinimo: minimumSalary,
        seniority: seniority,
        tecnologiaIds: technologyIds,
      ),
      AuthErrorMapper.describe,
    );
  }

  @override
  Future<void> updateRecruiterProfile({
    required String recruiterId,
    required String name,
    required String companyId,
    required String companyName,
    required String companyDescription,
    required String companyMonogram,
  }) {
    return guardFailure(
      () => _dataSource.actualizarReclutadorYEmpresa(
        reclutadorId: recruiterId,
        nombre: name,
        empresaId: companyId,
        empresaNombre: companyName,
        empresaDescripcion: companyDescription,
        empresaMonograma: companyMonogram,
      ),
      AuthErrorMapper.describe,
    );
  }

  AuthChange _toChange(AuthState state) {
    return AuthChange(
      type: state.event == AuthChangeEvent.signedIn
          ? AuthChangeType.signedIn
          : AuthChangeType.other,
      session: _toSession(state.session),
    );
  }

  AuthSession? _toSession(Session? session) {
    if (session == null) return null;
    return AuthSession(
      user: _toUser(session.user)!,
      providerToken: session.providerToken,
    );
  }

  AuthUser? _toUser(User? user) {
    if (user == null) return null;
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final provider = user.appMetadata['provider'];
    final providers = user.appMetadata['providers'];
    return AuthUser(
      id: user.id,
      email: (user.email ?? metadata['email'] as String? ?? '')
          .trim()
          .toLowerCase(),
      fullName: (metadata['full_name'] ?? metadata['name']) as String?,
      role: metadata['role'] as String?,
      signedInWithGoogle:
          provider == 'google' ||
          (providers is List && providers.contains('google')),
    );
  }
}
