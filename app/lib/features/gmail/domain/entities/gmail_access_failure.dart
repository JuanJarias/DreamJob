import '../../../../core/error/failure.dart';

/// Google rejected the access token, so the candidate has to connect the
/// Google account again before Gmail can be read.
class GmailAccessFailure extends Failure {
  const GmailAccessFailure()
    : super(
        'Tu acceso a Gmail expiró o no fue autorizado. Vuelve a conectar tu cuenta de Google.',
      );
}
