import 'package:flutter/foundation.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../vacancies/domain/entities/vacancy.dart';
import '../../../../core/error/supabase_error_mapper.dart';
import '../../data/datasources/applications_remote_data_source.dart';
import '../../domain/entities/application.dart';

class ApplicationsProvider extends ChangeNotifier {
  ApplicationsProvider({ApplicationsRepository? repository})
      : _repository = repository ?? SupabaseApplicationsRepository();

  final ApplicationsRepository _repository;

  bool _loading = false;
  bool _submitting = false;
  bool _candidateInitialized = false;
  String? _error;

  List<CandidateApplicationRecord> _postulacionesCandidato = [];
  List<MatchRecord> _matchesActivos = [];
  final Map<String, List<VacancyApplicantRecord>> _postulantesPorVacante = {};

  bool get loading => _loading;
  bool get submitting => _submitting;
  bool get candidateInitialized => _candidateInitialized;
  String? get error => _error;

  List<CandidateApplicationRecord> get postulacionesCandidato =>
      _postulacionesCandidato;
  List<MatchRecord> get matchesActivos => _matchesActivos;

  List<VacancyApplicantRecord> postulantesParaVacante(String vacanteId) =>
      _postulantesPorVacante[vacanteId] ?? const [];

  List<VacancyApplicantRecord> pendientesParaVacante(String vacanteId) =>
      postulantesParaVacante(vacanteId).where((p) => p.isPendiente).toList();

  List<VacancyApplicantRecord> evaluadosParaVacante(String vacanteId) =>
      postulantesParaVacante(vacanteId).where((p) => !p.isPendiente).toList();

  CandidateApplicationRecord? postulacionPorVacante(String vacanteId) {
    for (final p in _postulacionesCandidato) {
      if (p.vacanteId == vacanteId) return p;
    }
    return null;
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<void> cargarPostulacionesYMatchesCandidato(String usuarioId) async {
    _loading = true;
    _candidateInitialized = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.obtenerPostulacionesCandidato(usuarioId),
        _repository.obtenerMatchesUsuario(
          userId: usuarioId,
          role: UserRole.candidato,
        ),
      ]);
      _postulacionesCandidato = results[0] as List<CandidateApplicationRecord>;
      _matchesActivos = results[1] as List<MatchRecord>;
      _loading = false;
      _error = null;
    } catch (e) {
      _loading = false;
      _error = VacanciesErrorMapper.map(
        e,
        fallback: 'No pudimos cargar tus postulaciones, intenta de nuevo',
      );
    }
    notifyListeners();
  }

  Future<void> cargarMatches({
    required String userId,
    required UserRole role,
    String? empresaId,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _matchesActivos = await _repository.obtenerMatchesUsuario(
        userId: userId,
        role: role,
        empresaId: empresaId,
      );
      _loading = false;
      _error = null;
    } catch (e) {
      _loading = false;
      _error = VacanciesErrorMapper.map(
        e,
        fallback: 'No pudimos cargar tus matches, intenta de nuevo',
      );
    }
    notifyListeners();
  }

  Future<void> cargarPostulantesVacante(Vacancy vacante) async {
    final vacanteId = vacante.id;
    if (vacanteId == null || vacanteId.isEmpty) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final list = await _repository.obtenerPostulantesVacante(
        vacanteId,
        vacante: vacante,
      );
      _postulantesPorVacante[vacanteId] = list;
      _loading = false;
      _error = null;
    } catch (e) {
      _loading = false;
      _error = VacanciesErrorMapper.map(
        e,
        fallback: 'No pudimos cargar los postulantes, intenta de nuevo',
      );
    }
    notifyListeners();
  }

  Future<EvaluationResult?> evaluarPostulante({
    required Vacancy vacante,
    required VacancyApplicantRecord applicant,
    required bool aprobado,
    required String reclutadorId,
    String? nota,
  }) async {
    final vacanteId = vacante.id;
    if (vacanteId == null || vacanteId.isEmpty) {
      _error = 'La vacante no es válida';
      notifyListeners();
      return null;
    }

    final cleanNote = _normalizeNote(nota);
    if (cleanNote != null && cleanNote.length > 280) {
      _error = 'La observación no puede superar los 280 caracteres';
      notifyListeners();
      return null;
    }

    _submitting = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.evaluarPostulante(
        vacanteId: vacanteId,
        usuarioId: applicant.candidate.id,
        aprobado: aprobado,
        nota: cleanNote,
      );

      final now = DateTime.now();
      final currentList = List<VacancyApplicantRecord>.from(
        _postulantesPorVacante[vacanteId] ?? const [],
      );
      final updatedApplicant = applicant.copyWith(
        postulacionId: result.postulacionId,
        matchId: result.matchId,
        matchActivo: aprobado,
        revisadoPor: reclutadorId,
        estado: result.estado,
        notaEstado: cleanNote ?? applicant.notaEstado,
        updatedAt: now,
      );

      final idx = currentList.indexWhere(
        (item) => item.candidate.id == applicant.candidate.id,
      );
      if (idx != -1) {
        currentList[idx] = updatedApplicant;
      } else {
        currentList.insert(0, updatedApplicant);
      }
      _postulantesPorVacante[vacanteId] = currentList;

      if (aprobado && result.matchId != null) {
        final newMatch = MatchRecord(
          id: result.matchId!,
          usuarioId: applicant.candidate.id,
          vacanteId: vacanteId,
          reclutadorId: reclutadorId,
          activo: true,
          createdAt: now,
          postulacionId: result.postulacionId,
          estadoPostulacion: result.estado,
          notaEstado: cleanNote ?? applicant.notaEstado,
          vacante: vacante,
          candidate: applicant.candidate,
        );
        _matchesActivos = [
          newMatch,
          ..._matchesActivos.where((m) => m.id != newMatch.id),
        ];
      }

      _submitting = false;
      _error = null;
      notifyListeners();
      return result;
    } catch (e) {
      _submitting = false;
      _error = VacanciesErrorMapper.map(
        e,
        fallback: 'No pudimos registrar la evaluación del postulante',
      );
      notifyListeners();
      return null;
    }
  }

  Future<bool> actualizarEstado({
    required String postulacionId,
    required String estado,
    String? nota,
    String? vacanteId,
  }) async {
    final cleanNote = _normalizeNote(nota);
    if (cleanNote != null && cleanNote.length > 280) {
      _error = 'La observación no puede superar los 280 caracteres';
      notifyListeners();
      return false;
    }

    _submitting = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.actualizarEstadoPostulacion(
        postulacionId: postulacionId,
        estado: estado,
        nota: cleanNote,
      );

      _syncStageInMemory(
        postulacionId: postulacionId,
        estado: estado,
        cleanNote: cleanNote,
        updateNote: true,
        vacanteId: vacanteId,
      );

      _submitting = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _submitting = false;
      _error = VacanciesErrorMapper.map(
        e,
        fallback: 'No pudimos actualizar la etapa de la postulación',
      );
      notifyListeners();
      return false;
    }
  }

  /// Sincroniza en memoria el cambio automático a `en_entrevista` cuando se agenda una cita.
  void marcarEnEntrevistaLocal({
    String? postulacionId,
    String? matchId,
    String? vacanteId,
  }) {
    if ((postulacionId == null || postulacionId.isEmpty) &&
        (matchId == null || matchId.isEmpty)) {
      return;
    }
    _syncStageInMemory(
      postulacionId: postulacionId,
      matchId: matchId,
      estado: ApplicationStages.enEntrevista,
      cleanNote: null,
      updateNote: false,
      vacanteId: vacanteId,
    );
    notifyListeners();
  }

  void _syncStageInMemory({
    String? postulacionId,
    String? matchId,
    required String estado,
    required String? cleanNote,
    required bool updateNote,
    String? vacanteId,
  }) {
    final now = DateTime.now();
    final isClosing = estado == ApplicationStages.cerrada;

    bool matchesPostOrMatch(String? pId, String? mId) {
      if (postulacionId != null &&
          postulacionId.isNotEmpty &&
          pId == postulacionId) {
        return true;
      }
      if (matchId != null && matchId.isNotEmpty && mId == matchId) {
        return true;
      }
      return false;
    }

    final keysToUpdate = (vacanteId != null &&
            _postulantesPorVacante.containsKey(vacanteId))
        ? <String>[vacanteId]
        : _postulantesPorVacante.keys.toList();

    for (final key in keysToUpdate) {
      _postulantesPorVacante[key] = _postulantesPorVacante[key]!
          .map(
            (item) => matchesPostOrMatch(item.postulacionId, item.matchId)
                ? item.copyWith(
                    estado: estado,
                    notaEstado: updateNote ? cleanNote : item.notaEstado,
                    clearNotaEstado: updateNote && cleanNote == null,
                    matchActivo: !isClosing && item.matchId != null,
                    updatedAt: now,
                  )
                : item,
          )
          .toList();
    }

    if (isClosing) {
      _matchesActivos = _matchesActivos
          .where((m) => !matchesPostOrMatch(m.postulacionId, m.id))
          .toList();
    } else {
      _matchesActivos = _matchesActivos
          .map(
            (m) => matchesPostOrMatch(m.postulacionId, m.id)
                ? m.copyWith(
                    estadoPostulacion: estado,
                    notaEstado: updateNote ? cleanNote : m.notaEstado,
                    clearNotaEstado: updateNote && cleanNote == null,
                  )
                : m,
          )
          .toList();
    }

    _postulacionesCandidato = _postulacionesCandidato
        .map(
          (p) => matchesPostOrMatch(p.id, p.matchId)
              ? p.copyWith(
                  estado: estado,
                  notaEstado: updateNote ? cleanNote : p.notaEstado,
                  clearNotaEstado: updateNote && cleanNote == null,
                  matchActivo: !isClosing && p.matchId != null,
                  updatedAt: now,
                  enEntrevistaEn: estado == ApplicationStages.enEntrevista
                      ? (p.enEntrevistaEn ?? now)
                      : p.enEntrevistaEn,
                  cerradaEn: isClosing ? (p.cerradaEn ?? now) : p.cerradaEn,
                )
              : p,
        )
        .toList();
  }

  static String? _normalizeNote(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
