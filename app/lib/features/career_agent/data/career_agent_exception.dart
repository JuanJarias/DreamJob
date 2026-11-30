/// Error returned by the career-agent Edge Function, with a message that is
/// already readable by the candidate.
class CareerAgentException implements Exception {
  final String code;
  final String message;

  const CareerAgentException(this.code, this.message);

  @override
  String toString() => 'CareerAgentException($code): $message';
}
