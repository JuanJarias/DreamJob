class GmailApiException implements Exception {
  final int statusCode;
  final String message;

  const GmailApiException(this.statusCode, this.message);

  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'GmailApiException($statusCode): $message';
}
