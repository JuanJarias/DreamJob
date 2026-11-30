import 'package:flutter/foundation.dart';
import '../../../vacancies/domain/entities/vacancy.dart';
import '../../domain/services/ats_scorer.dart';
import '../../domain/entities/career_agent.dart';
import '../../../../core/error/failure.dart';
import '../../domain/usecases/get_base_resume_usecase.dart';
import '../../domain/usecases/save_base_resume_usecase.dart';
import '../../domain/usecases/extract_resume_text_usecase.dart';
import '../../domain/usecases/tailor_documents_usecase.dart';
import '../../domain/usecases/save_tailored_documents_usecase.dart';
import '../../domain/usecases/log_ats_action_usecase.dart';

const int maxBaseResumeLength = 12000;

/// Matches the limit of the career-agent Edge Function.
const int maxResumeFileBytes = 5 * 1024 * 1024;

/// Tailors the base resume and a cover letter to one vacancy (#52).
class DocumentsAgentProvider extends ChangeNotifier {
  DocumentsAgentProvider({
    required this._getBaseResume,
    required this._saveBaseResume,
    required this._extractResumeText,
    required this._tailorDocuments,
    required this._saveTailoredDocuments,
    required this._logAtsAction,
  });

  final GetBaseResumeUseCase _getBaseResume;
  final SaveBaseResumeUseCase _saveBaseResume;
  final ExtractResumeTextUseCase _extractResumeText;
  final TailorDocumentsUseCase _tailorDocuments;
  final SaveTailoredDocumentsUseCase _saveTailoredDocuments;
  final LogAtsActionUseCase _logAtsAction;

  String? _loadedUserId;
  String? _baseResume;
  bool _loadingResume = false;
  bool _savingResume = false;
  bool _readingFile = false;
  bool _tailoring = false;
  String? _error;
  String? _warning;
  String? _vacancyId;
  TailoredDocuments? _result;
  AtsScore? _initialScore;
  AtsScore? _finalScore;

  String? get baseResume => _baseResume;
  bool get hasBaseResume => (_baseResume ?? '').trim().isNotEmpty;
  bool get loadingResume => _loadingResume;
  bool get savingResume => _savingResume;
  bool get readingFile => _readingFile;
  bool get tailoring => _tailoring;
  String? get error => _error;
  String? get warning => _warning;
  TailoredDocuments? get result => _result;
  AtsScore? get initialScore => _initialScore;
  AtsScore? get finalScore => _finalScore;

  /// Results belong to one vacancy; opening another one starts clean.
  TailoredDocuments? resultFor(String? vacancyId) =>
      vacancyId == _vacancyId ? _result : null;

  void clearMessages() {
    if (_error == null && _warning == null) return;
    _error = null;
    _warning = null;
    notifyListeners();
  }

  Future<void> loadBaseResume(String userId) async {
    if (_loadedUserId == userId) return;
    _loadingResume = true;
    _error = null;
    notifyListeners();
    try {
      _baseResume = await _getBaseResume(userId);
      _loadedUserId = userId;
    } catch (e) {
      _error = failureMessage(
        e,
        fallback: 'No pudimos cargar tu hoja de vida base, intenta de nuevo',
      );
    }
    _loadingResume = false;
    notifyListeners();
  }

  /// Reads an uploaded PDF or .docx and returns its text so the candidate can
  /// review it before saving, or null when it could not be read.
  Future<String?> readResumeFile(List<int> bytes) async {
    if (bytes.length > maxResumeFileBytes) {
      _error = 'El archivo supera los 5 MB';
      notifyListeners();
      return null;
    }
    _readingFile = true;
    _error = null;
    notifyListeners();
    try {
      final text = await _extractResumeText(bytes);
      _readingFile = false;
      notifyListeners();
      return text;
    } catch (e) {
      _readingFile = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos leer el archivo, intenta con otro',
      );
      notifyListeners();
      return null;
    }
  }

  Future<bool> saveBaseResume({
    required String userId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      _error = 'Pega el texto de tu hoja de vida antes de guardarla';
      notifyListeners();
      return false;
    }
    if (trimmed.length > maxBaseResumeLength) {
      _error =
          'La hoja de vida no puede superar los $maxBaseResumeLength caracteres';
      notifyListeners();
      return false;
    }

    _savingResume = true;
    _error = null;
    notifyListeners();
    try {
      await _saveBaseResume(userId: userId, text: trimmed);
      _baseResume = trimmed;
      _loadedUserId = userId;
      _savingResume = false;
      notifyListeners();
      return true;
    } catch (e) {
      _savingResume = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos guardar tu hoja de vida, intenta de nuevo',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> tailor({
    required String userId,
    required Vacancy vacancy,
  }) async {
    final vacancyId = vacancy.id;
    final base = _baseResume;
    if (vacancyId == null) return false;
    if (base == null || base.trim().isEmpty) {
      _error = 'Guarda primero tu hoja de vida base';
      notifyListeners();
      return false;
    }

    _tailoring = true;
    _error = null;
    _warning = null;
    notifyListeners();

    final keywords = extractVacancyKeywords(vacancy);
    final initial = scoreDocument(document: base, keywords: keywords);

    try {
      final documents = await _tailorDocuments(vacancyId);
      final tailored = scoreDocument(
        document: documents.resume,
        keywords: keywords,
      );
      _vacancyId = vacancyId;
      _result = documents;
      _initialScore = initial;
      _finalScore = tailored;
      _tailoring = false;
      notifyListeners();

      await _persist(
        userId: userId,
        vacancy: vacancy,
        documents: documents,
        initial: initial,
        tailored: tailored,
      );
      return true;
    } catch (e) {
      _tailoring = false;
      _error = failureMessage(
        e,
        fallback: 'El agente no pudo adaptar tus documentos, intenta de nuevo',
      );
      notifyListeners();
      return false;
    }
  }

  Future<void> _persist({
    required String userId,
    required Vacancy vacancy,
    required TailoredDocuments documents,
    required AtsScore initial,
    required AtsScore tailored,
  }) async {
    try {
      await _saveTailoredDocuments(
        userId: userId,
        vacancyId: vacancy.id!,
        documents: documents,
        initialScore: initial.score,
        finalScore: tailored.score,
        covered: tailored.covered,
        missing: tailored.missing,
      );
      await _logAtsAction(
        userId: userId,
        vacancyId: vacancy.id,
        action: AtsLogActions.documentsTailored,
        detail: {
          'vacante': vacancy.titulo,
          'puntaje_inicial': initial.score,
          'puntaje_final': tailored.score,
        },
      );
    } catch (_) {
      // The documents are already on screen; losing the history entry must
      // not hide them.
      _warning =
          'Tus documentos están listos, pero no pudimos guardarlos en tu historial';
      notifyListeners();
    }
  }
}
