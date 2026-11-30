const Map<String, String> _accents = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  'ñ': 'n',
};

const Set<String> stopwords = {
  // Spanish
  'para', 'como', 'con', 'que', 'una', 'uno', 'los', 'las', 'del', 'por',
  'sus', 'este', 'esta', 'estos', 'estas', 'entre', 'sobre', 'tambien',
  'muy', 'mas', 'pero', 'cuando', 'donde', 'desde', 'hasta', 'nuestro',
  'nuestra', 'nuestros', 'nuestras', 'equipo', 'empresa', 'trabajo',
  'buscamos', 'experiencia', 'conocimiento', 'conocimientos', 'manejo',
  'cual', 'cuales', 'tienes', 'tiene', 'eres', 'seras', 'sera', 'puedes',
  'tus', 'les', 'todo', 'todos', 'cada', 'otros', 'otras', 'ser', 'estar',
  'hacer', 'parte', 'nivel', 'anos', 'ano', 'persona', 'personas',
  'vacante', 'cargo', 'puesto', 'requisitos', 'funciones', 'responsable',
  'deseable', 'plus', 'bien', 'gran', 'nuevo', 'nuevas', 'nuevos',
  // English
  'the', 'and', 'with', 'for', 'you', 'your', 'our', 'are', 'will', 'from',
  'this', 'that', 'have', 'has', 'team', 'work', 'years', 'experience',
};

/// Lowercase, accent-free text so `Programación` and `programacion` match.
String normalizeText(String text) {
  final lower = text.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString();
}

/// Meaningful words of a text, without stopwords and very short tokens.
List<String> contentTokens(String text) {
  return normalizeText(text)
      .split(RegExp(r'[^a-z0-9+#.]+'))
      .map((t) => t.replaceAll(RegExp(r'^\.+|\.+$'), ''))
      .where((t) => t.length >= 3 && !stopwords.contains(t))
      .toList();
}
