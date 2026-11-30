import 'package:flutter/foundation.dart';
import '../../data/datasources/gmail_remote_data_source.dart';
import '../../domain/entities/verification_email.dart';

class VerificationCodesProvider extends ChangeNotifier {
  VerificationCodesProvider({GmailRepository? repository})
      : _repository = repository ?? HttpGmailRepository();

  final GmailRepository _repository;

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
      _codes = await _repository.fetchRecentVerificationCodes(accessToken);
      _needsGoogleConnection = false;
      _lastCheckedAt = DateTime.now();
    } on GmailApiException catch (e) {
      if (e.isUnauthorized) {
        _needsGoogleConnection = true;
        _error =
            'Tu acceso a Gmail expiró o no fue autorizado. Vuelve a conectar tu cuenta de Google.';
      } else {
        _error = 'Gmail no respondió correctamente, intenta de nuevo';
      }
    } catch (e) {
      _error = _looksLikeNetworkError(e)
          ? 'No hay conexión a internet. Revisa tu conexión e intenta de nuevo'
          : 'No pudimos leer tus correos, intenta de nuevo';
    }
    _loading = false;
    notifyListeners();
  }

  bool _looksLikeNetworkError(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('clientexception') ||
        text.contains('connection');
  }
}
