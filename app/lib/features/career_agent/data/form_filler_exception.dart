/// Error returned by the form-filler worker, with a message that is already
/// readable by the candidate.
class FormFillerException implements Exception {
  final String code;
  final String message;

  const FormFillerException(this.code, this.message);

  @override
  String toString() => 'FormFillerException($code): $message';
}
