/// Signed-in account as the domain sees it, without Supabase types.
class AuthUser {
  final String id;
  final String email;
  final String? fullName;

  /// Role stored in the account metadata. Null for a Google account that has
  /// not finished the DreamJob sign-up yet.
  final String? role;
  final bool signedInWithGoogle;

  const AuthUser({
    required this.id,
    required this.email,
    this.fullName,
    this.role,
    this.signedInWithGoogle = false,
  });

  bool get isGoogleUserWithoutRole => signedInWithGoogle && role == null;
}

class AuthSession {
  final AuthUser user;

  /// OAuth token returned by Google, used to read Gmail.
  final String? providerToken;

  const AuthSession({required this.user, this.providerToken});
}

enum AuthChangeType { signedIn, other }

class AuthChange {
  final AuthChangeType type;
  final AuthSession? session;

  const AuthChange({required this.type, this.session});
}
