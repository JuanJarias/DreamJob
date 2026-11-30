class VerificationEmail {
  final String id;
  final String sender;
  final String subject;
  final String code;
  final DateTime? receivedAt;

  const VerificationEmail({
    required this.id,
    required this.sender,
    required this.subject,
    required this.code,
    this.receivedAt,
  });
}

class GmailApiException implements Exception {
  final int statusCode;
  final String message;

  const GmailApiException(this.statusCode, this.message);

  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'GmailApiException($statusCode): $message';
}
