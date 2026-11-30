import 'package:flutter/foundation.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/career_agent.dart';
import '../../domain/entities/form_automation.dart';
import '../../domain/usecases/fill_external_form_usecase.dart';
import '../../domain/usecases/log_ats_action_usecase.dart';
import '../../domain/usecases/read_external_form_usecase.dart';

/// Reads and fills external application forms with a remote browser
/// (Playwright), so the candidate only reviews and presses submit (#53).
class FormAutomationProvider extends ChangeNotifier {
  FormAutomationProvider({
    required this._readExternalForm,
    required this._fillExternalForm,
    required this._logAtsAction,
  });

  final ReadExternalFormUseCase _readExternalForm;
  final FillExternalFormUseCase _fillExternalForm;
  final LogAtsActionUseCase _logAtsAction;

  ExternalForm? _form;
  FormFillReport? _report;
  bool _reading = false;
  bool _filling = false;
  String? _error;

  ExternalForm? get form => _form;
  FormFillReport? get report => _report;
  bool get reading => _reading;
  bool get filling => _filling;
  bool get busy => _reading || _filling;
  String? get error => _error;

  void reset() {
    _form = null;
    _report = null;
    _error = null;
    notifyListeners();
  }

  /// Questions of the form, one per line, ready for the answer drafts.
  String get questionsText =>
      (_form?.fields ?? const []).map((f) => f.label).join('\n');

  Future<ExternalForm?> readForm(String url) async {
    if (url.trim().isEmpty) {
      _error = 'Pega el enlace del formulario';
      notifyListeners();
      return null;
    }
    _reading = true;
    _report = null;
    _error = null;
    notifyListeners();
    try {
      _form = await _readExternalForm(url);
    } catch (e) {
      _form = null;
      _error = failureMessage(
        e,
        fallback: 'No pudimos leer el formulario, intenta de nuevo',
      );
    }
    _reading = false;
    notifyListeners();
    return _form;
  }

  /// Fills the form with the reviewed drafts, which follow the order of the
  /// fields read by [readForm].
  Future<bool> fillForm({
    required String userId,
    String? vacancyId,
    required List<FormAnswerDraft> drafts,
  }) async {
    final form = _form;
    if (form == null) {
      _error = 'Primero lee el formulario desde su enlace';
      notifyListeners();
      return false;
    }
    final answers = [
      for (var i = 0; i < form.fields.length && i < drafts.length; i++)
        if (!drafts[i].needsInput)
          FieldAnswer(index: form.fields[i].index, value: drafts[i].answer),
    ];

    _filling = true;
    _error = null;
    notifyListeners();
    try {
      final report = await _fillExternalForm(url: form.url, answers: answers);
      _report = report;
      _filling = false;
      notifyListeners();
      await _log(userId: userId, vacancyId: vacancyId, report: report);
      return true;
    } catch (e) {
      _filling = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos llenar el formulario, intenta de nuevo',
      );
      notifyListeners();
      return false;
    }
  }

  Future<void> _log({
    required String userId,
    String? vacancyId,
    required FormFillReport report,
  }) async {
    try {
      await _logAtsAction(
        userId: userId,
        vacancyId: vacancyId,
        action: AtsLogActions.formAutofilled,
        detail: {
          'formulario_url': report.url,
          'campos_llenados': report.filledCount,
          'campos': [
            for (final r in report.results)
              {
                'pregunta': r.label,
                'respuesta': r.value,
                'estado': r.filled ? 'llenado' : 'omitido',
                'motivo': ?r.reason,
              },
          ],
        },
      );
    } catch (_) {
      // The form is already filled; a failed log entry must not hide that.
    }
  }
}
