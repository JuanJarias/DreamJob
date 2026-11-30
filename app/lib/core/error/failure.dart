/// Error that crosses from the data layer to presentation.
///
/// [message] is already written for the end user. It is null when the cause
/// was not recognized, so each screen shows its own fallback text.
class Failure implements Exception {
  const Failure([this.message]);

  final String? message;

  @override
  String toString() => message ?? 'Failure';
}

/// Message to show for [error], or [fallback] when the cause is unknown.
String failureMessage(Object error, {required String fallback}) {
  return error is Failure ? error.message ?? fallback : fallback;
}
