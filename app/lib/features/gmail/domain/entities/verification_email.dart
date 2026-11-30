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
