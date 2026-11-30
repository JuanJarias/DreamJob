final RegExp _keyword = RegExp(
  r'(c[oó]digo|code|verificaci[oó]n|verification|verify|otp|pin|contrase[ñn]a temporal|one-time)',
  caseSensitive: false,
);
// Digits glued to "/", "." or ":" plus more digits are dates, times or amounts.
final RegExp _candidate = RegExp(r'(?<!\d|\d[/.,:])(\d{4,8})(?!\d|[/.,:]\d)');
final RegExp _splitCode = RegExp(r'(?<!\d)(\d{3})[\s-](\d{3})(?!\d)');

const int _windowAfter = 90;
const int _windowBefore = 40;

/// Finds the one-time code in the subject or snippet of a verification email.
/// Returns null when the text does not look like a verification message.
String? extractVerificationCode(String text) {
  // "123 456" and "123-456" are common ways of printing six digit codes.
  final normalized = text.replaceAllMapped(
    _splitCode,
    (m) => '${m.group(1)}${m.group(2)}',
  );

  for (final keyword in _keyword.allMatches(normalized)) {
    final after = normalized.substring(
      keyword.end,
      (keyword.end + _windowAfter).clamp(0, normalized.length),
    );
    final found = _firstCode(after);
    if (found != null) return found;

    final before = normalized.substring(
      (keyword.start - _windowBefore).clamp(0, normalized.length),
      keyword.start,
    );
    final codesBefore = _candidate
        .allMatches(before)
        .map((m) => m.group(1)!)
        .where(_isCode);
    if (codesBefore.isNotEmpty) return codesBefore.last;
  }
  return null;
}

String? _firstCode(String text) {
  for (final match in _candidate.allMatches(text)) {
    final value = match.group(1)!;
    if (_isCode(value)) return value;
  }
  return null;
}

/// Four digit numbers that look like years are dates, not codes.
bool _isCode(String value) {
  if (value.length != 4) return true;
  final number = int.parse(value);
  return number < 1900 || number > 2100;
}
