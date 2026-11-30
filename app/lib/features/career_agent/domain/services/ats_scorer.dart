import '../../../vacancies/domain/entities/vacancy.dart';
import 'text_normalizer.dart';

class AtsScore {
  final int score;
  final List<String> covered;
  final List<String> missing;

  const AtsScore({
    required this.score,
    required this.covered,
    required this.missing,
  });

  List<String> get keywords => [...covered, ...missing];
}

/// Keywords an ATS would look for: the required technologies first, then the
/// most repeated words of the title and description.
List<String> extractVacancyKeywords(Vacancy vacancy, {int maxKeywords = 12}) {
  final keywords = <String>[];
  final seen = <String>{};

  void add(String keyword) {
    final key = normalizeText(keyword.trim());
    if (key.isEmpty || seen.contains(key)) return;
    seen.add(key);
    keywords.add(keyword.trim());
  }

  for (final tech in vacancy.tecnologias) {
    add(tech.nombre);
  }

  final counts = <String, int>{};
  final titleTokens = contentTokens(vacancy.titulo);
  for (final token in [...titleTokens, ...contentTokens(vacancy.descripcion)]) {
    counts[token] = (counts[token] ?? 0) + 1;
  }
  // Title words weigh more because recruiters filter by the role name.
  for (final token in titleTokens) {
    counts[token] = (counts[token] ?? 0) + 2;
  }
  final ranked = counts.entries.toList()
    ..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      return byCount != 0 ? byCount : a.key.compareTo(b.key);
    });
  for (final entry in ranked) {
    if (keywords.length >= maxKeywords) break;
    add(entry.key);
  }
  return keywords.take(maxKeywords).toList();
}

/// Share of the vacancy keywords present in [document], from 0 to 100.
AtsScore scoreDocument({
  required String document,
  required List<String> keywords,
}) {
  if (keywords.isEmpty) {
    return const AtsScore(score: 0, covered: [], missing: []);
  }
  final normalized = ' ${normalizeText(document)} ';
  final covered = <String>[];
  final missing = <String>[];
  for (final keyword in keywords) {
    final pattern = RegExp(
      '(^|[^a-z0-9])${RegExp.escape(normalizeText(keyword))}(\$|[^a-z0-9])',
    );
    if (pattern.hasMatch(normalized)) {
      covered.add(keyword);
    } else {
      missing.add(keyword);
    }
  }
  return AtsScore(
    score: (covered.length * 100 / keywords.length).round(),
    covered: covered,
    missing: missing,
  );
}
