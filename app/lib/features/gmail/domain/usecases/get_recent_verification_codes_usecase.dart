import '../entities/verification_email.dart';
import '../repositories/gmail_repository.dart';

/// Verification codes received in the last day, newest first.
class GetRecentVerificationCodesUseCase {
  const GetRecentVerificationCodesUseCase(this._repository);

  final GmailRepository _repository;

  Future<List<VerificationEmail>> call(String accessToken) {
    return _repository.fetchRecentVerificationCodes(accessToken);
  }
}
