import '../../../../core/error/failure.dart';
import '../../domain/entities/gmail_access_failure.dart';
import '../../domain/entities/verification_email.dart';
import '../../domain/repositories/gmail_repository.dart';
import '../datasources/gmail_remote_data_source.dart';
import '../gmail_api_exception.dart';

class GmailRepositoryImpl implements GmailRepository {
  GmailRepositoryImpl(this._dataSource);

  final GmailRemoteDataSource _dataSource;

  @override
  Future<List<VerificationEmail>> fetchRecentVerificationCodes(
    String accessToken,
  ) async {
    try {
      return await _dataSource.fetchRecentVerificationCodes(accessToken);
    } on GmailApiException catch (e) {
      if (e.isUnauthorized) throw const GmailAccessFailure();
      throw const Failure('Gmail no respondió correctamente, intenta de nuevo');
    } catch (e) {
      throw Failure(
        _looksLikeNetworkError(e)
            ? 'No hay conexión a internet. Revisa tu conexión e intenta de nuevo'
            : null,
      );
    }
  }

  bool _looksLikeNetworkError(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('clientexception') ||
        text.contains('connection');
  }
}
