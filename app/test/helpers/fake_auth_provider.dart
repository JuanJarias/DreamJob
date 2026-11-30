import 'package:dreamjob/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:dreamjob/features/auth/domain/repositories/auth_repository.dart';
import 'package:dreamjob/features/auth/domain/usecases/get_current_session_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/watch_auth_changes_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/sign_out_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/sign_in_with_google_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/connect_google_account_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/find_candidate_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/save_user_role_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/create_candidate_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/get_candidate_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/get_recruiter_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/register_recruiter_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/update_candidate_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/update_candidate_preferences_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/update_recruiter_profile_usecase.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/vacancies/domain/entities/technology.dart';
import '../fakes/fake_auth_repository.dart';
import 'providers.dart';

class FakeAuthProvider extends AuthProvider {
  FakeAuthProvider({AuthRemoteDataSource? repository})
    : this._(AuthRepositoryImpl(repository ?? FakeAuthRepository()));

  FakeAuthProvider._(AuthRepository auth)
    : super(
        getCurrentSession: GetCurrentSessionUseCase(auth),
        watchAuthChanges: WatchAuthChangesUseCase(auth),
        signIn: SignInUseCase(auth),
        signUp: SignUpUseCase(auth),
        signOut: SignOutUseCase(auth, buildFakePush()),
        signInWithGoogle: SignInWithGoogleUseCase(auth),
        connectGoogleAccount: ConnectGoogleAccountUseCase(auth),
        findCandidateProfile: FindCandidateProfileUseCase(auth),
        saveUserRole: SaveUserRoleUseCase(auth),
        createCandidateProfile: CreateCandidateProfileUseCase(auth),
        getCandidateProfile: GetCandidateProfileUseCase(auth),
        getRecruiterProfile: GetRecruiterProfileUseCase(auth),
        registerRecruiter: RegisterRecruiterUseCase(auth),
        updateCandidateProfile: UpdateCandidateProfileUseCase(auth),
        updateCandidatePreferences: UpdateCandidatePreferencesUseCase(auth),
        updateRecruiterProfile: UpdateRecruiterProfileUseCase(auth),
      );

  UserRole? _customRole;
  CandidateProfile? _customCandidate;
  RecruiterProfile? _customRecruiter;
  bool _customLoading = false;
  String? _customError;

  bool signUpRecruiterCalled = false;
  int signUpRecruiterCallCount = 0;
  Map<String, dynamic>? lastSignUpRecruiterArgs;

  bool signUpCandidateCalled = false;
  int signUpCandidateCallCount = 0;
  Map<String, dynamic>? lastSignUpCandidateArgs;

  bool updateCandidateCalled = false;
  int updateCandidateCallCount = 0;
  Map<String, dynamic>? lastUpdateCandidateArgs;

  bool updatePreferencesCalled = false;
  int updatePreferencesCallCount = 0;
  Map<String, dynamic>? lastUpdatePreferencesArgs;

  bool updateRecruiterCalled = false;
  int updateRecruiterCallCount = 0;
  Map<String, dynamic>? lastUpdateRecruiterArgs;

  bool signOutCalled = false;

  void setCandidate({
    required String nombre,
    required String email,
    required String ciudad,
    String candidateId = 'fake-cand-1',
    DateTime? fechaNacimiento,
    String? resumenPerfil,
    String? modalidadPreferida,
    int? salarioMinimo,
    String? seniority,
    List<Technology> tecnologias = const [],
  }) {
    _customRole = UserRole.candidato;
    _customCandidate = CandidateProfile(
      id: candidateId,
      nombre: nombre,
      email: email,
      ciudad: ciudad,
      fechaNacimiento: fechaNacimiento ?? DateTime(2000, 5, 15),
      resumenPerfil: resumenPerfil,
      modalidadPreferida: modalidadPreferida,
      salarioMinimo: salarioMinimo,
      seniority: seniority,
      tecnologias: tecnologias,
    );
    _customRecruiter = null;
    notifyListeners();
  }

  void setRecruiter({
    required String nombre,
    required String email,
    required String empresaNombre,
    required String empresaDescripcion,
    required String empresaMonograma,
    String empresaId = 'fake-emp-1',
    String recruiterId = 'fake-rec-1',
  }) {
    _customRole = UserRole.reclutador;
    _customRecruiter = RecruiterProfile(
      id: recruiterId,
      nombre: nombre,
      email: email,
      empresa: CompanyProfile(
        id: empresaId,
        nombre: empresaNombre,
        descripcion: empresaDescripcion,
        monograma: empresaMonograma,
      ),
    );
    _customCandidate = null;
    notifyListeners();
  }

  void setRole(UserRole? role) {
    _customRole = role;
    notifyListeners();
  }

  void setLoading(bool loading) {
    _customLoading = loading;
    notifyListeners();
  }

  void setError(String? error) {
    _customError = error;
    notifyListeners();
  }

  @override
  bool get loading => _customLoading;

  @override
  String? get error => _customError;

  @override
  UserRole? get role => _customRole ?? super.role;

  @override
  CandidateProfile? get candidate => _customCandidate ?? super.candidate;

  @override
  RecruiterProfile? get recruiter => _customRecruiter ?? super.recruiter;

  @override
  bool get isAuthenticated => role != null;

  @override
  Future<bool> signUpRecruiter({
    required String nombre,
    required String email,
    required String password,
    required String empresaNombre,
    required String empresaDescripcion,
    required String empresaMonograma,
  }) async {
    signUpRecruiterCalled = true;
    signUpRecruiterCallCount++;
    lastSignUpRecruiterArgs = {
      'nombre': nombre,
      'email': email,
      'password': password,
      'empresaNombre': empresaNombre,
      'empresaDescripcion': empresaDescripcion,
      'empresaMonograma': empresaMonograma,
    };
    return true;
  }

  @override
  Future<bool> signUpCandidate({
    required String nombre,
    required String email,
    required String password,
    required String ciudad,
    required DateTime fechaNacimiento,
    String? resumenPerfil,
  }) async {
    signUpCandidateCalled = true;
    signUpCandidateCallCount++;
    lastSignUpCandidateArgs = {
      'nombre': nombre,
      'email': email,
      'password': password,
      'ciudad': ciudad,
      'fechaNacimiento': fechaNacimiento,
      'resumenPerfil': resumenPerfil,
    };
    return true;
  }

  @override
  Future<bool> updateCandidateProfile({
    required String nombre,
    required String ciudad,
    String? resumenPerfil,
  }) async {
    updateCandidateCalled = true;
    updateCandidateCallCount++;
    lastUpdateCandidateArgs = {
      'nombre': nombre,
      'ciudad': ciudad,
      'resumenPerfil': resumenPerfil,
    };

    if (_customCandidate != null) {
      _customCandidate = _customCandidate!.copyWith(
        nombre: nombre,
        ciudad: ciudad,
        resumenPerfil: resumenPerfil,
      );
      notifyListeners();
    }
    return true;
  }

  @override
  Future<bool> updateCandidatePreferences({
    required String modalidadPreferida,
    int? salarioMinimo,
    required String seniority,
    required List<Technology> tecnologias,
  }) async {
    updatePreferencesCalled = true;
    updatePreferencesCallCount++;
    lastUpdatePreferencesArgs = {
      'modalidadPreferida': modalidadPreferida,
      'salarioMinimo': salarioMinimo,
      'seniority': seniority,
      'tecnologias': tecnologias,
    };

    if (tecnologias.isEmpty) {
      _customError = 'Debes seleccionar al menos una tecnología';
      notifyListeners();
      return false;
    }

    if (_customCandidate != null) {
      _customCandidate = _customCandidate!.copyWith(
        modalidadPreferida: modalidadPreferida,
        salarioMinimo: salarioMinimo,
        clearSalarioMinimo: salarioMinimo == null,
        seniority: seniority,
        tecnologias: List<Technology>.from(tecnologias),
      );
      _customError = null;
      notifyListeners();
    }
    return true;
  }

  @override
  Future<bool> updateRecruiterProfile({
    required String nombre,
    required String empresaNombre,
    required String empresaDescripcion,
    required String empresaMonograma,
  }) async {
    updateRecruiterCalled = true;
    updateRecruiterCallCount++;
    lastUpdateRecruiterArgs = {
      'nombre': nombre,
      'empresaNombre': empresaNombre,
      'empresaDescripcion': empresaDescripcion,
      'empresaMonograma': empresaMonograma,
    };

    if (_customRecruiter != null) {
      _customRecruiter = RecruiterProfile(
        id: _customRecruiter!.id,
        nombre: nombre,
        email: _customRecruiter!.email,
        empresa: CompanyProfile(
          id: _customRecruiter!.empresa.id,
          nombre: empresaNombre,
          descripcion: empresaDescripcion,
          monograma: empresaMonograma,
        ),
      );
      notifyListeners();
    }
    return true;
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
    _customRole = null;
    _customCandidate = null;
    _customRecruiter = null;
    await super.signOut();
  }
}
