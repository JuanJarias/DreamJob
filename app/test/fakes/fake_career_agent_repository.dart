import 'package:dreamjob/features/career_agent/data/datasources/career_agent_remote_data_source.dart';
import 'package:dreamjob/features/career_agent/domain/entities/career_agent.dart';

class FakeCareerAgentRepository implements CareerAgentRemoteDataSource {
  FakeCareerAgentRepository({
    this.baseResume,
    List<FrequentAnswer>? faq,
    this.tailored = const TailoredDocuments(
      resume:
          'Perfil: Desarrollador Flutter y Dart con Firebase en apps móviles.',
      coverLetter: 'Estimado equipo de NovaTech Labs: me interesa el cargo.',
      highlightedKeywords: ['Flutter', 'Firebase'],
    ),
  }) : faq = List<FrequentAnswer>.from(faq ?? const []);

  String? baseResume;
  final List<FrequentAnswer> faq;
  TailoredDocuments tailored;
  Object? tailorError;
  Object? draftError;
  bool failSaves = false;
  final List<Map<String, dynamic>> savedDocuments = [];
  final List<Map<String, dynamic>> log = [];
  final List<List<String>> draftedQuestions = [];
  int _ids = 1;

  @override
  Future<String?> fetchBaseResume(String userId) async => baseResume;

  @override
  Future<void> saveBaseResume({
    required String userId,
    required String text,
  }) async {
    baseResume = text;
  }

  String extractedResume = 'Hoja de vida leída del archivo';
  Exception? extractError;
  List<int>? lastUploadedBytes;

  @override
  Future<String> extractResumeText(List<int> bytes) async {
    lastUploadedBytes = bytes;
    final error = extractError;
    if (error != null) throw error;
    return extractedResume;
  }

  @override
  Future<TailoredDocuments> tailorDocuments(String vacancyId) async {
    final error = tailorError;
    if (error != null) throw error;
    return tailored;
  }

  @override
  Future<void> saveTailoredDocuments({
    required String userId,
    required String vacancyId,
    required TailoredDocuments documents,
    required int initialScore,
    required int finalScore,
    required List<String> covered,
    required List<String> missing,
  }) async {
    if (failSaves) throw Exception('Simulated save failure');
    savedDocuments.add({
      'vacancyId': vacancyId,
      'initial': initialScore,
      'final': finalScore,
      'covered': covered,
      'missing': missing,
    });
  }

  @override
  Future<List<String>> draftFormAnswers({
    String? vacancyId,
    required List<String> questions,
  }) async {
    final error = draftError;
    if (error != null) throw error;
    draftedQuestions.add(questions);
    return questions.map((q) => 'Respuesta del agente para: $q').toList();
  }

  @override
  Future<List<FrequentAnswer>> fetchFrequentAnswers(String userId) async =>
      List<FrequentAnswer>.from(faq);

  @override
  Future<FrequentAnswer> saveFrequentAnswer({
    required String userId,
    String? id,
    required String question,
    required String answer,
  }) async {
    final saved = FrequentAnswer(
      id: id ?? 'faq-${_ids++}',
      question: question,
      answer: answer,
    );
    faq
      ..removeWhere((f) => f.id == saved.id)
      ..insert(0, saved);
    return saved;
  }

  @override
  Future<void> deleteFrequentAnswer(String id) async {
    faq.removeWhere((f) => f.id == id);
  }

  @override
  Future<void> logAction({
    required String userId,
    String? vacancyId,
    required String action,
    Map<String, dynamic> detail = const {},
  }) async {
    if (failSaves) throw Exception('Simulated log failure');
    log.add({'action': action, 'vacancyId': vacancyId, 'detail': detail});
  }

  @override
  Future<List<AtsLogEntry>> fetchAtsLog(String userId) async {
    var i = 0;
    return log.reversed
        .map(
          (entry) => AtsLogEntry(
            id: 'log-${i++}',
            action: entry['action'] as String,
            vacancyId: entry['vacancyId'] as String?,
            detail: entry['detail'] as Map<String, dynamic>,
            createdAt: DateTime(2026, 11, 29, 10),
          ),
        )
        .toList();
  }
}
