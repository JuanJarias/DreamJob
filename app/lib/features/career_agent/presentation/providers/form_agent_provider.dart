import 'package:flutter/foundation.dart';
import '../../domain/services/faq_matcher.dart';
import '../../domain/entities/career_agent.dart';
import '../../../../core/error/failure.dart';
import '../../domain/usecases/get_frequent_answers_usecase.dart';
import '../../domain/usecases/save_frequent_answer_usecase.dart';
import '../../domain/usecases/delete_frequent_answer_usecase.dart';
import '../../domain/usecases/draft_form_answers_usecase.dart';
import '../../domain/usecases/log_ats_action_usecase.dart';
import '../../domain/usecases/get_ats_log_usecase.dart';

const int maxFormQuestions = 15;
const int maxQuestionLength = 300;
const String _pendingAnswer = '[Completar: respuesta]';

/// Prepares answers for external application forms and keeps the auditable
/// ATS log of what the candidate sent (#53).
class FormAgentProvider extends ChangeNotifier {
  FormAgentProvider({
    required this._getFrequentAnswers,
    required this._saveFrequentAnswer,
    required this._deleteFrequentAnswer,
    required this._draftFormAnswers,
    required this._logAtsAction,
    required this._getAtsLog,
  });

  final GetFrequentAnswersUseCase _getFrequentAnswers;
  final SaveFrequentAnswerUseCase _saveFrequentAnswer;
  final DeleteFrequentAnswerUseCase _deleteFrequentAnswer;
  final DraftFormAnswersUseCase _draftFormAnswers;
  final LogAtsActionUseCase _logAtsAction;
  final GetAtsLogUseCase _getAtsLog;

  String? _faqUserId;
  List<FrequentAnswer> _faq = [];
  bool _loadingFaq = false;
  bool _savingFaq = false;
  List<FormAnswerDraft> _drafts = [];
  String? _draftVacancyId;
  bool _drafting = false;
  bool _submitted = false;
  String? _error;
  List<AtsLogEntry> _log = [];
  bool _loadingLog = false;

  List<FrequentAnswer> get faq => _faq;
  bool get loadingFaq => _loadingFaq;
  bool get savingFaq => _savingFaq;
  List<FormAnswerDraft> get drafts => _drafts;
  bool get drafting => _drafting;
  bool get submitted => _submitted;
  String? get error => _error;
  List<AtsLogEntry> get log => _log;
  bool get loadingLog => _loadingLog;

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  void resetDrafts() {
    _drafts = [];
    _draftVacancyId = null;
    _submitted = false;
    _error = null;
    notifyListeners();
  }

  /// Splits the pasted form into questions, one per line.
  static List<String> parseQuestions(String raw) {
    return raw
        .split('\n')
        .map(
          (line) => line.replaceFirst(RegExp(r'^\s*(\d+[.)-]|[-*•])\s*'), ''),
        )
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  static String? validateQuestions(List<String> questions) {
    if (questions.isEmpty) {
      return 'Pega al menos una pregunta del formulario, una por línea';
    }
    if (questions.length > maxFormQuestions) {
      return 'El agente puede diligenciar hasta $maxFormQuestions preguntas a la vez';
    }
    if (questions.any((q) => q.length > maxQuestionLength)) {
      return 'Cada pregunta debe tener máximo $maxQuestionLength caracteres';
    }
    return null;
  }

  Future<void> loadFaq(String userId, {bool forceRefresh = false}) async {
    if (_faqUserId == userId && !forceRefresh) return;
    _loadingFaq = true;
    _error = null;
    notifyListeners();
    try {
      _faq = await _getFrequentAnswers(userId);
      _faqUserId = userId;
    } catch (e) {
      _error = failureMessage(
        e,
        fallback: 'No pudimos cargar tus respuestas frecuentes',
      );
    }
    _loadingFaq = false;
    notifyListeners();
  }

  Future<bool> saveFaq({
    required String userId,
    String? id,
    required String question,
    required String answer,
  }) async {
    final q = question.trim();
    final a = answer.trim();
    if (q.length < 3 || a.isEmpty) {
      _error = 'Escribe la pregunta y su respuesta';
      notifyListeners();
      return false;
    }
    if (q.length > maxQuestionLength || a.length > 2000) {
      _error = 'La pregunta admite 300 caracteres y la respuesta 2000';
      notifyListeners();
      return false;
    }

    _savingFaq = true;
    _error = null;
    notifyListeners();
    try {
      final saved = await _saveFrequentAnswer(
        userId: userId,
        id: id,
        question: q,
        answer: a,
      );
      _faq = [saved, ..._faq.where((f) => f.id != saved.id)];
      _savingFaq = false;
      notifyListeners();
      return true;
    } catch (e) {
      _savingFaq = false;
      _error = failureMessage(e, fallback: 'No pudimos guardar la respuesta');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteFaq(String id) async {
    final previous = _faq;
    _faq = _faq.where((f) => f.id != id).toList();
    notifyListeners();
    try {
      await _deleteFrequentAnswer(id);
      return true;
    } catch (e) {
      _faq = previous;
      _error = failureMessage(e, fallback: 'No pudimos eliminar la respuesta');
      notifyListeners();
      return false;
    }
  }

  /// Answers from the saved bank are reused as they are; only the rest go to
  /// the agent, which keeps the output consistent and cheaper.
  Future<bool> draftAnswers({
    required String userId,
    String? vacancyId,
    required String rawQuestions,
    String? formUrl,
  }) async {
    final questions = parseQuestions(rawQuestions);
    final validation = validateQuestions(questions);
    if (validation != null) {
      _error = validation;
      notifyListeners();
      return false;
    }

    _drafting = true;
    _submitted = false;
    _error = null;
    notifyListeners();

    await loadFaq(userId);
    final drafts = <FormAnswerDraft?>[
      for (final q in questions)
        switch (findSavedAnswer(q, _faq)) {
          final FrequentAnswer saved => FormAnswerDraft(
            question: q,
            answer: saved.answer,
            source: AnswerSources.savedAnswer,
          ),
          null => null,
        },
    ];

    final pendingIndexes = [
      for (var i = 0; i < drafts.length; i++)
        if (drafts[i] == null) i,
    ];

    var ok = true;
    if (pendingIndexes.isNotEmpty) {
      try {
        final answers = await _draftFormAnswers(
          vacancyId: vacancyId,
          questions: [for (final i in pendingIndexes) questions[i]],
        );
        for (var j = 0; j < pendingIndexes.length; j++) {
          final index = pendingIndexes[j];
          drafts[index] = FormAnswerDraft(
            question: questions[index],
            answer: j < answers.length ? answers[j] : _pendingAnswer,
            source: AnswerSources.agent,
          );
        }
      } catch (e) {
        ok = false;
        _error = failureMessage(
          e,
          fallback:
              'El agente no pudo redactar algunas respuestas, complétalas manualmente',
        );
      }
    }

    _drafts = [
      for (var i = 0; i < questions.length; i++)
        drafts[i] ??
            FormAnswerDraft(
              question: questions[i],
              answer: _pendingAnswer,
              source: AnswerSources.agent,
            ),
    ];
    _draftVacancyId = vacancyId;
    _drafting = false;
    notifyListeners();

    await _safeLog(
      userId: userId,
      action: AtsLogActions.formFilled,
      detail: {
        'preguntas': questions.length,
        'desde_banco': questions.length - pendingIndexes.length,
        'desde_agente': ok ? pendingIndexes.length : 0,
        'formulario_url': ?formUrl,
      },
    );
    return ok;
  }

  void updateDraft(int index, String answer) {
    if (index < 0 || index >= _drafts.length) return;
    _drafts = [..._drafts]..[index] = _drafts[index].copyWith(answer: answer);
    notifyListeners();
  }

  Future<void> registerCopy({required String userId, required int index}) {
    return _safeLog(
      userId: userId,
      action: AtsLogActions.answerCopied,
      detail: {'pregunta': _drafts[index].question},
    );
  }

  Future<bool> saveDraftToBank({required String userId, required int index}) {
    final draft = _drafts[index];
    return saveFaq(
      userId: userId,
      question: draft.question,
      answer: draft.answer,
    );
  }

  Future<bool> markSubmitted({required String userId, String? formUrl}) async {
    if (_drafts.isEmpty) return false;
    if (_drafts.any((d) => d.needsInput)) {
      _error = 'Completa las respuestas marcadas antes de registrar el envío';
      notifyListeners();
      return false;
    }
    try {
      await _logAtsAction(
        userId: userId,
        vacancyId: _draftVacancyId,
        action: AtsLogActions.formSubmitted,
        detail: {
          'formulario_url': ?formUrl,
          'respuestas': _drafts.map((d) => d.toLogMap()).toList(),
        },
      );
      _submitted = true;
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = failureMessage(
        e,
        fallback: 'No pudimos registrar el envío en tu bitácora',
      );
      notifyListeners();
      return false;
    }
  }

  Future<void> loadLog(String userId) async {
    _loadingLog = true;
    _error = null;
    notifyListeners();
    try {
      _log = await _getAtsLog(userId);
    } catch (e) {
      _error = failureMessage(e, fallback: 'No pudimos cargar tu bitácora');
    }
    _loadingLog = false;
    notifyListeners();
  }

  Future<void> _safeLog({
    required String userId,
    required String action,
    Map<String, dynamic> detail = const {},
  }) async {
    try {
      await _logAtsAction(
        userId: userId,
        vacancyId: _draftVacancyId,
        action: action,
        detail: detail,
      );
    } catch (_) {
      // Intermediate events are informative; only the final submission must
      // be confirmed to the candidate.
    }
  }
}
