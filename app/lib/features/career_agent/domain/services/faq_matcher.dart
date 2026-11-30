import '../entities/career_agent.dart';
import 'text_normalizer.dart';

/// Returns the saved answer whose question shares most words with
/// [question], when the overlap is strong enough to reuse it as is.
FrequentAnswer? findSavedAnswer(
  String question,
  List<FrequentAnswer> bank, {
  double threshold = 0.5,
}) {
  final target = contentTokens(question).toSet();
  if (target.isEmpty) return null;

  FrequentAnswer? best;
  var bestScore = 0.0;
  for (final entry in bank) {
    final tokens = contentTokens(entry.question).toSet();
    if (tokens.isEmpty) continue;
    final overlap = target.intersection(tokens).length;
    final score = overlap / target.union(tokens).length;
    if (score > bestScore) {
      bestScore = score;
      best = entry;
    }
  }
  return bestScore >= threshold ? best : null;
}
