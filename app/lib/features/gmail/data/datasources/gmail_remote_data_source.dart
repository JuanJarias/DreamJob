import 'dart:convert';

import 'package:http/http.dart' as http;
import '../../domain/entities/verification_email.dart';
import '../gmail_api_exception.dart';
import '../../domain/services/otp_extractor.dart';

abstract class GmailRemoteDataSource {
  /// Verification codes received in the last day, newest first.
  Future<List<VerificationEmail>> fetchRecentVerificationCodes(
    String accessToken,
  );
}

class GmailRemoteDataSourceImpl implements GmailRemoteDataSource {
  GmailRemoteDataSourceImpl({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const String _messagesUrl =
      'https://gmail.googleapis.com/gmail/v1/users/me/messages';
  static const String searchQuery =
      'newer_than:1d (código OR codigo OR code OR verificación OR verification OR OTP)';
  static const int maxMessages = 10;

  @override
  Future<List<VerificationEmail>> fetchRecentVerificationCodes(
    String accessToken,
  ) async {
    final headers = {'Authorization': 'Bearer $accessToken'};
    final listUri = Uri.parse(_messagesUrl).replace(
      queryParameters: {'q': searchQuery, 'maxResults': '$maxMessages'},
    );
    final list = await _getJson(listUri, headers);
    final ids = ((list['messages'] as List<dynamic>?) ?? const [])
        .map((m) => (m as Map<String, dynamic>)['id'] as String)
        .toList();

    final messages = await Future.wait(
      ids.map(
        (id) => _getJson(
          Uri.parse('$_messagesUrl/$id').replace(
            queryParameters: {
              'format': 'metadata',
              'metadataHeaders': ['From', 'Subject'],
            },
          ),
          headers,
        ),
      ),
    );

    final codes = messages
        .map(_toVerificationEmail)
        .whereType<VerificationEmail>()
        .toList();
    codes.sort((a, b) {
      final aDate = a.receivedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.receivedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return codes;
  }

  Future<Map<String, dynamic>> _getJson(
    Uri uri,
    Map<String, String> headers,
  ) async {
    final response = await _client.get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw GmailApiException(response.statusCode, response.body);
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  VerificationEmail? _toVerificationEmail(Map<String, dynamic> message) {
    final payload = message['payload'] as Map<String, dynamic>? ?? const {};
    final headerList = (payload['headers'] as List<dynamic>?) ?? const [];
    String header(String name) {
      for (final h in headerList) {
        final map = h as Map<String, dynamic>;
        if ((map['name'] as String).toLowerCase() == name.toLowerCase()) {
          return map['value'] as String? ?? '';
        }
      }
      return '';
    }

    final subject = header('Subject');
    final snippet = _unescapeHtml(message['snippet'] as String? ?? '');
    final code = extractVerificationCode('$subject\n$snippet');
    if (code == null) return null;

    final internalDate = int.tryParse('${message['internalDate']}');
    return VerificationEmail(
      id: message['id'] as String,
      sender: _displaySender(header('From')),
      subject: subject,
      code: code,
      receivedAt: internalDate == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(internalDate),
    );
  }

  /// `Acme <no-reply@acme.com>` becomes `Acme`.
  String _displaySender(String from) {
    final name = from.split('<').first.replaceAll('"', '').trim();
    return name.isEmpty ? from.replaceAll(RegExp('[<>]'), '').trim() : name;
  }

  String _unescapeHtml(String text) {
    return text
        .replaceAll('&#39;', "'")
        .replaceAll('&quot;', '"')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&');
  }
}
