import '../entities/auth_session.dart';
import '../entities/profiles.dart';

abstract class AuthRepository {
  AuthSession? getCurrentSession();

  /// Emits every sign-in, sign-out and token refresh.
  Stream<AuthChange> watchAuthChanges();

  Future<AuthUser?> signIn({required String email, required String password});

  Future<AuthUser?> signUp({
    required String email,
    required String password,
    required UserRole role,
  });

  Future<void> signOut();

  /// Opens the Google consent screen. The session arrives later through the auth changes stream.
  Future<void> signInWithGoogle();

  /// Links Google to the signed-in account so Gmail can be read.
  Future<void> connectGoogleAccount();

  /// Candidate profile of a Google account, or null when it was never created.
  Future<CandidateProfile?> findCandidateProfile(String userId);

  Future<void> saveUserRole(UserRole role);

  Future<void> createCandidateProfile(CandidateProfile profile);

  Future<CandidateProfile> getCandidateProfile(String userId);

  Future<RecruiterProfile> getRecruiterProfile(String userId);

  Future<void> registerRecruiter({
    required String name,
    required String email,
    required String companyName,
    required String companyDescription,
    required String companyMonogram,
  });

  Future<void> updateCandidateProfile({
    required String userId,
    required String name,
    required String city,
    String? summary,
  });

  Future<void> updateCandidatePreferences({
    required String userId,
    required String preferredModality,
    int? minimumSalary,
    required String seniority,
    required List<String> technologyIds,
  });

  Future<void> updateRecruiterProfile({
    required String recruiterId,
    required String name,
    required String companyId,
    required String companyName,
    required String companyDescription,
    required String companyMonogram,
  });
}
