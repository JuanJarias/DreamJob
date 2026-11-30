import '../../../../core/error/guard.dart';
import '../agent_error_mapper.dart';
import '../datasources/career_agent_remote_data_source.dart';
import '../../domain/entities/career_agent.dart';
import '../../domain/repositories/career_agent_repository.dart';

class CareerAgentRepositoryImpl implements CareerAgentRepository {
  CareerAgentRepositoryImpl(this._dataSource);

  final CareerAgentRemoteDataSource _dataSource;

  @override
  Future<String?> fetchBaseResume(String userId) {
    return guardFailure(
      () => _dataSource.fetchBaseResume(userId),
      describeAgentError,
    );
  }

  @override
  Future<void> saveBaseResume({required String userId, required String text}) {
    return guardFailure(
      () => _dataSource.saveBaseResume(userId: userId, text: text),
      describeAgentError,
    );
  }

  @override
  Future<TailoredDocuments> tailorDocuments(String vacancyId) {
    return guardFailure(
      () => _dataSource.tailorDocuments(vacancyId),
      describeAgentError,
    );
  }

  @override
  Future<String> extractResumeText(List<int> bytes) {
    return guardFailure(
      () => _dataSource.extractResumeText(bytes),
      describeAgentError,
    );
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
  }) {
    return guardFailure(
      () => _dataSource.saveTailoredDocuments(
        userId: userId,
        vacancyId: vacancyId,
        documents: documents,
        initialScore: initialScore,
        finalScore: finalScore,
        covered: covered,
        missing: missing,
      ),
      describeAgentError,
    );
  }

  @override
  Future<List<String>> draftFormAnswers({
    String? vacancyId,
    required List<String> questions,
  }) {
    return guardFailure(
      () => _dataSource.draftFormAnswers(
        vacancyId: vacancyId,
        questions: questions,
      ),
      describeAgentError,
    );
  }

  @override
  Future<List<FrequentAnswer>> fetchFrequentAnswers(String userId) {
    return guardFailure(
      () => _dataSource.fetchFrequentAnswers(userId),
      describeAgentError,
    );
  }

  @override
  Future<FrequentAnswer> saveFrequentAnswer({
    required String userId,
    String? id,
    required String question,
    required String answer,
  }) {
    return guardFailure(
      () => _dataSource.saveFrequentAnswer(
        userId: userId,
        id: id,
        question: question,
        answer: answer,
      ),
      describeAgentError,
    );
  }

  @override
  Future<void> deleteFrequentAnswer(String id) {
    return guardFailure(
      () => _dataSource.deleteFrequentAnswer(id),
      describeAgentError,
    );
  }

  @override
  Future<void> logAction({
    required String userId,
    String? vacancyId,
    required String action,
    Map<String, dynamic> detail = const {},
  }) {
    return guardFailure(
      () => _dataSource.logAction(
        userId: userId,
        vacancyId: vacancyId,
        action: action,
        detail: detail,
      ),
      describeAgentError,
    );
  }

  @override
  Future<List<AtsLogEntry>> fetchAtsLog(String userId) {
    return guardFailure(
      () => _dataSource.fetchAtsLog(userId),
      describeAgentError,
    );
  }
}
