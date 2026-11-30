import '../entities/verification_email.dart';

abstract class GmailRepository {
  /// Verification codes received in the last day, newest first. Throws a
  /// GmailAccessFailure when the Google token is no longer valid.
  Future<List<VerificationEmail>> fetchRecentVerificationCodes(
    String accessToken,
  );
}
