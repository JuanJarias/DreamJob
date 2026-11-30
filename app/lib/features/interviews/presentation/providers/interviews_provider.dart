import 'package:flutter/foundation.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../domain/entities/interview.dart';
import '../../../../core/error/failure.dart';
import '../../domain/usecases/get_user_interviews_usecase.dart';
import '../../domain/usecases/schedule_interview_usecase.dart';
import '../../domain/usecases/reschedule_interview_usecase.dart';
import '../../domain/usecases/cancel_interview_usecase.dart';
import '../../domain/usecases/mark_interview_completed_usecase.dart';
import '../../domain/usecases/save_candidate_interview_note_usecase.dart';

class InterviewsProvider extends ChangeNotifier {
  InterviewsProvider({
    required this._getUserInterviews,
    required this._scheduleInterview,
    required this._rescheduleInterview,
    required this._cancelInterview,
    required this._markInterviewCompleted,
    required this._saveCandidateInterviewNote,
    DateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? DateTime.now;

  final GetUserInterviewsUseCase _getUserInterviews;
  final ScheduleInterviewUseCase _scheduleInterview;
  final RescheduleInterviewUseCase _rescheduleInterview;
  final CancelInterviewUseCase _cancelInterview;
  final MarkInterviewCompletedUseCase _markInterviewCompleted;
  final SaveCandidateInterviewNoteUseCase _saveCandidateInterviewNote;
  final DateTime Function() _nowProvider;

  bool _loading = false;
  bool _submitting = false;
  bool _initialized = false;
  String? _error;
  List<InterviewRecord> _entrevistas = [];

  bool get loading => _loading;
  bool get submitting => _submitting;
  bool get initialized => _initialized;
  String? get error => _error;
  List<InterviewRecord> get entrevistas => _entrevistas;

  DateTime get currentNow => _nowProvider();

  /// Entrevistas pendientes/programadas ordenadas por la fecha más cercana.
  List<InterviewRecord> get proximas {
    final list = _entrevistas.where((e) => e.isProgramada).toList();
    list.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
    return list;
  }

  /// Entrevistas realizadas o canceladas ordenadas de la más reciente a la más antigua.
  List<InterviewRecord> get historial {
    final list = _entrevistas
        .where((e) => e.isRealizada || e.isCancelada)
        .toList();
    list.sort((a, b) => b.fechaHora.compareTo(a.fechaHora));
    return list;
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<void> cargarEntrevistas({
    required String userId,
    required UserRole role,
    String? empresaId,
  }) async {
    _loading = true;
    _initialized = true;
    _error = null;
    notifyListeners();

    try {
      _entrevistas = await _getUserInterviews(
        userId: userId,
        role: role,
        companyId: empresaId,
      );
      _loading = false;
      _error = null;
    } catch (e) {
      _loading = false;
      _error = failureMessage(
        e,
        fallback:
            'No pudimos cargar tu agenda de entrevistas, intenta de nuevo',
      );
    }
    notifyListeners();
  }

  String? validarEntrevista({
    required String etapa,
    required DateTime? fechaHora,
    required String modalidad,
    required String detalleAcceso,
    String? notasPreparacion,
  }) {
    if (!InterviewStages.values.contains(etapa)) {
      return 'Selecciona una etapa de entrevista válida';
    }
    if (!InterviewModalities.values.contains(modalidad)) {
      return 'Selecciona una modalidad válida';
    }
    if (fechaHora == null) {
      return 'Selecciona la fecha y hora de la entrevista';
    }
    if (!fechaHora.isAfter(_nowProvider())) {
      return 'La fecha y hora deben ser posteriores al momento actual';
    }
    if (detalleAcceso.trim().isEmpty) {
      return modalidad == InterviewModalities.virtual
          ? 'Ingresa el enlace de la reunión virtual'
          : 'Ingresa la dirección del encuentro presencial';
    }
    final cleanNotes = _normalize(notasPreparacion);
    if (cleanNotes != null && cleanNotes.length > 500) {
      return 'Las notas de preparación no pueden superar los 500 caracteres';
    }
    return null;
  }

  Future<InterviewRecord?> programarEntrevista({
    required String matchId,
    String? postulacionId,
    required String etapa,
    required DateTime? fechaHora,
    required String modalidad,
    required String detalleAcceso,
    String? notasPreparacion,
  }) async {
    final validationError = validarEntrevista(
      etapa: etapa,
      fechaHora: fechaHora,
      modalidad: modalidad,
      detalleAcceso: detalleAcceso,
      notasPreparacion: notasPreparacion,
    );
    if (validationError != null) {
      _error = validationError;
      notifyListeners();
      return null;
    }

    _submitting = true;
    _error = null;
    notifyListeners();

    try {
      final created = await _scheduleInterview(
        matchId: matchId,
        applicationId: postulacionId,
        stage: etapa,
        dateTime: fechaHora!,
        modality: modalidad,
        accessDetail: detalleAcceso.trim(),
        preparationNotes: _normalize(notasPreparacion),
      );
      _upsertInMemory(created);
      _submitting = false;
      _error = null;
      notifyListeners();
      return created;
    } catch (e) {
      _submitting = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos programar la entrevista, intenta de nuevo',
      );
      notifyListeners();
      return null;
    }
  }

  Future<InterviewRecord?> reprogramarEntrevista({
    required String entrevistaId,
    required String etapa,
    required DateTime? fechaHora,
    required String modalidad,
    required String detalleAcceso,
    String? notasPreparacion,
  }) async {
    final validationError = validarEntrevista(
      etapa: etapa,
      fechaHora: fechaHora,
      modalidad: modalidad,
      detalleAcceso: detalleAcceso,
      notasPreparacion: notasPreparacion,
    );
    if (validationError != null) {
      _error = validationError;
      notifyListeners();
      return null;
    }

    _submitting = true;
    _error = null;
    notifyListeners();

    try {
      final updated = await _rescheduleInterview(
        interviewId: entrevistaId,
        stage: etapa,
        dateTime: fechaHora!,
        modality: modalidad,
        accessDetail: detalleAcceso.trim(),
        preparationNotes: _normalize(notasPreparacion),
      );
      _upsertInMemory(updated);
      _submitting = false;
      _error = null;
      notifyListeners();
      return updated;
    } catch (e) {
      _submitting = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos reprogramar la entrevista, intenta de nuevo',
      );
      notifyListeners();
      return null;
    }
  }

  Future<bool> cancelarEntrevista({
    required String entrevistaId,
    required String motivo,
  }) async {
    final cleanReason = _normalize(motivo);
    if (cleanReason == null) {
      _error = 'Debes indicar el motivo de la cancelación';
      notifyListeners();
      return false;
    }
    if (cleanReason.length > 280) {
      _error = 'El motivo de cancelación no puede superar los 280 caracteres';
      notifyListeners();
      return false;
    }

    _submitting = true;
    _error = null;
    notifyListeners();

    try {
      final updated = await _cancelInterview(
        interviewId: entrevistaId,
        reason: cleanReason,
      );
      _upsertInMemory(updated);
      _submitting = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _submitting = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos cancelar la entrevista, intenta de nuevo',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> marcarComoRealizada(String entrevistaId) async {
    _submitting = true;
    _error = null;
    notifyListeners();

    try {
      final updated = await _markInterviewCompleted(interviewId: entrevistaId);
      _upsertInMemory(updated);
      _submitting = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _submitting = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos marcar la entrevista como realizada',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> guardarNotaCandidato({
    required String entrevistaId,
    required String nota,
  }) async {
    final cleanNote = _normalize(nota);
    if (cleanNote == null) {
      _error = 'Escribe una nota personal antes de guardar';
      notifyListeners();
      return false;
    }
    if (cleanNote.length > 500) {
      _error = 'La nota personal no puede superar los 500 caracteres';
      notifyListeners();
      return false;
    }

    _submitting = true;
    _error = null;
    notifyListeners();

    try {
      final updated = await _saveCandidateInterviewNote(
        interviewId: entrevistaId,
        note: cleanNote,
      );
      _upsertInMemory(updated);
      _submitting = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _submitting = false;
      _error = failureMessage(
        e,
        fallback: 'No pudimos guardar tu balance personal, intenta de nuevo',
      );
      notifyListeners();
      return false;
    }
  }

  void _upsertInMemory(InterviewRecord record) {
    final idx = _entrevistas.indexWhere((e) => e.id == record.id);
    if (idx != -1) {
      _entrevistas = List<InterviewRecord>.from(_entrevistas)..[idx] = record;
    } else {
      _entrevistas = [record, ..._entrevistas];
    }
  }

  static String? _normalize(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
