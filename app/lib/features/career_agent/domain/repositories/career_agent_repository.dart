import '../entities/career_agent.dart';

abstract class CareerAgentRepository {
  Future<String?> fetchBaseResume(String userId);

  Future<void> saveBaseResume({required String userId, required String text});

  Future<TailoredDocuments> tailorDocuments(String vacancyId);

  /// Reads the text of a resume uploaded as PDF or Word (.docx).
  Future<String> extractResumeText(List<int> bytes);

  Future<void> saveTailoredDocuments({
    required String userId,
    required String vacancyId,
    required TailoredDocuments documents,
    required int initialScore,
    required int finalScore,
    required List<String> covered,
    required List<String> missing,
  });

  /// Asks the agent for one answer per question, in the same order.
  Future<List<String>> draftFormAnswers({
    String? vacancyId,
    required List<String> questions,
  });

  Future<List<FrequentAnswer>> fetchFrequentAnswers(String userId);

  Future<FrequentAnswer> saveFrequentAnswer({
    required String userId,
    String? id,
    required String question,
    required String answer,
  });

  Future<void> deleteFrequentAnswer(String id);

  Future<void> logAction({
    required String userId,
    String? vacancyId,
    required String action,
    Map<String, dynamic> detail = const {},
  });

  Future<List<AtsLogEntry>> fetchAtsLog(String userId);
}
