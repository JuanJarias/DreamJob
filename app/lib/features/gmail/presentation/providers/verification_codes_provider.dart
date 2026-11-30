import 'package:flutter/foundation.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/gmail_access_failure.dart';
import '../../domain/entities/verification_email.dart';
import '../../domain/usecases/get_recent_verification_codes_usecase.dart';

class VerificationCodesProvider extends ChangeNotifier {
  VerificationCodesProvider({
    required this._getRecentVerificationCodes,
  });

  final GetRecentVerificationCodesUseCase _getRecentVerificationCodes;

  bool _loading = false;
  bool _needsGoogleConnection = false;
  String? _error;
  List<VerificationEmail> _codes = [];
  DateTime? _lastCheckedAt;

  bool get loading => _loading;
  bool get needsGoogleConnection => _needsGoogleConnection;
  String? get error => _error;
  List<VerificationEmail> get codes => _codes;
  DateTime? get lastCheckedAt => _lastCheckedAt;

  Future<void> load(String? accessToken) async {
    if (accessToken == null || accessToken.isEmpty) {
      _needsGoogleConnection = true;
      _codes = [];
      _error = null;
      notifyListeners();
      return;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _codes = await _getRecentVerificationCodes(accessToken);
      _needsGoogleConnection = false;
      _lastCheckedAt = DateTime.now();
    } on GmailAccessFailure catch (e) {
      _needsGoogleConnection = true;
      _error = e.message;
    } catch (e) {
      _error = failureMessage(
        e,
        fallback: 'No pudimos leer tus correos, intenta de nuevo',
      );
    }
    _loading = false;
    notifyListeners();
  }
}
