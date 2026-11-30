/// Calcula la edad cumplida en años a partir de [birthDate].
int calculateAge(DateTime birthDate, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  var age = reference.year - birthDate.year;
  if (reference.month < birthDate.month ||
      (reference.month == birthDate.month && reference.day < birthDate.day)) {
    age--;
  }
  return age;
}

/// Formatea una fecha como `dd/MM/yyyy`.
String formatShortDate(DateTime date) {
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  final y = date.year.toString().padLeft(4, '0');
  return '$d/$m/$y';
}

/// Formatea una fecha como `yyyy-MM-dd`.
String formatIsoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Formatea fecha y hora corta como `dd/MM/yyyy · HH:mm`.
String formatShortDateTime(DateTime date) {
  final hh = date.hour.toString().padLeft(2, '0');
  final mm = date.minute.toString().padLeft(2, '0');
  return '${formatShortDate(date)} · $hh:$mm';
}
