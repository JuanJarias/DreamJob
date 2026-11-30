import 'package:dreamjob/features/applications/data/datasources/applications_remote_data_source.dart';
import 'package:dreamjob/features/applications/domain/entities/application.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';

/// Implementación en memoria de [ApplicationsRemoteDataSource] para pruebas de Sprint 3.
class FakeApplicationsRepository implements ApplicationsRemoteDataSource {
  FakeApplicationsRepository({
    List<CandidateApplicationRecord>? postulacionesIniciales,
    List<VacancyApplicantRecord>? postulantesIniciales,
    List<MatchRecord>? matchesIniciales,
  })  : _postulaciones =
            List<CandidateApplicationRecord>.from(postulacionesIniciales ?? const []),
        _postulantes =
            List<VacancyApplicantRecord>.from(postulantesIniciales ?? const []),
        _matches = List<MatchRecord>.from(matchesIniciales ?? const []);

  final List<CandidateApplicationRecord> _postulaciones;
  final List<VacancyApplicantRecord> _postulantes;
  final List<MatchRecord> _matches;
  int _seq = 1;

  bool shouldThrow = false;
  Object? errorToThrow;

  bool evaluarLlamado = false;
  bool actualizarEstadoLlamado = false;
  String? ultimaEtapaActualizada;
  String? ultimaNotaActualizada;

  void _checkError() {
    if (shouldThrow) {
      throw errorToThrow ??
          Exception('Error simulado en FakeApplicationsRepository');
    }
  }

  void seedPostulacion(CandidateApplicationRecord record) {
    _postulaciones.add(record);
  }

  void seedPostulante(VacancyApplicantRecord applicant) {
    _postulantes.add(applicant);
  }

  void seedMatch(MatchRecord match) {
    _matches.add(match);
  }

  @override
  Future<List<CandidateApplicationRecord>> obtenerPostulacionesCandidato(
    String usuarioId,
  ) async {
    _checkError();
    final list = _postulaciones.where((p) => p.usuarioId == usuarioId).toList();
    list.sort((a, b) {
      final da = a.updatedAt ?? a.createdAt;
      final db = b.updatedAt ?? b.createdAt;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
    return list;
  }

  @override
  Future<List<VacancyApplicantRecord>> obtenerPostulantesVacante(
    String vacanteId, {
    Vacancy? vacante,
  }) async {
    _checkError();
    return _postulantes
        .where((a) => a.vacanteId == vacanteId)
        .map((a) => vacante != null && a.vacante == null ? a.copyWith(vacante: vacante) : a)
        .toList();
  }

  @override
  Future<EvaluationResult> evaluarPostulante({
    required String vacanteId,
    required String usuarioId,
    required bool aprobado,
    String? nota,
  }) async {
    _checkError();
    evaluarLlamado = true;
    final cleanNote =
        (nota == null || nota.trim().isEmpty) ? null : nota.trim();

    final idx = _postulantes.indexWhere(
      (a) => a.vacanteId == vacanteId && a.candidate.id == usuarioId,
    );
    final existingPostId = idx != -1 ? _postulantes[idx].postulacionId : null;
    final postId = existingPostId ?? 'fake-post-${_seq++}';
    final estadoFinal = aprobado
        ? ApplicationStages.matchConfirmado
        : ApplicationStages.cerrada;

    String? matchId;
    if (aprobado) {
      final existingMatchIdx = _matches.indexWhere(
        (m) => m.vacanteId == vacanteId && m.usuarioId == usuarioId,
      );
      if (existingMatchIdx != -1) {
        matchId = _matches[existingMatchIdx].id;
        _matches[existingMatchIdx] = _matches[existingMatchIdx].copyWith(
          activo: true,
          estadoPostulacion: estadoFinal,
          notaEstado: cleanNote,
        );
      } else {
        matchId = 'fake-match-${_seq++}';
        final vac = idx != -1 ? _postulantes[idx].vacante : null;
        final cand = idx != -1 ? _postulantes[idx].candidate : null;
        _matches.insert(
          0,
          MatchRecord(
            id: matchId,
            usuarioId: usuarioId,
            vacanteId: vacanteId,
            reclutadorId: vac?.reclutadorId ?? 'rec-1',
            activo: true,
            createdAt: DateTime.now(),
            postulacionId: postId,
            estadoPostulacion: estadoFinal,
            notaEstado: cleanNote,
            vacante: vac,
            candidate: cand,
          ),
        );
      }
    }

    if (idx != -1) {
      _postulantes[idx] = _postulantes[idx].copyWith(
        postulacionId: postId,
        matchId: matchId,
        matchActivo: aprobado,
        revisadoPor: 'rec-1',
        estado: estadoFinal,
        notaEstado: cleanNote ?? _postulantes[idx].notaEstado,
        updatedAt: DateTime.now(),
      );
    }

    final postIdx = _postulaciones.indexWhere(
      (p) => p.vacanteId == vacanteId && p.usuarioId == usuarioId,
    );
    if (postIdx != -1) {
      _postulaciones[postIdx] = _postulaciones[postIdx].copyWith(
        matchId: matchId,
        matchActivo: aprobado,
        estado: estadoFinal,
        notaEstado: cleanNote ?? _postulaciones[postIdx].notaEstado,
        updatedAt: DateTime.now(),
      );
    }

    return EvaluationResult(
      matchId: matchId,
      postulacionId: postId,
      estado: estadoFinal,
      aprobado: aprobado,
    );
  }

  @override
  Future<void> actualizarEstadoPostulacion({
    required String postulacionId,
    required String estado,
    String? nota,
  }) async {
    _checkError();
    actualizarEstadoLlamado = true;
    ultimaEtapaActualizada = estado;
    final cleanNote =
        (nota == null || nota.trim().isEmpty) ? null : nota.trim();
    ultimaNotaActualizada = cleanNote;

    for (var i = 0; i < _postulantes.length; i++) {
      if (_postulantes[i].postulacionId == postulacionId) {
        _postulantes[i] = _postulantes[i].copyWith(
          estado: estado,
          notaEstado: cleanNote,
          clearNotaEstado: cleanNote == null,
          updatedAt: DateTime.now(),
        );
      }
    }

    for (var i = 0; i < _postulaciones.length; i++) {
      if (_postulaciones[i].id == postulacionId) {
        _postulaciones[i] = _postulaciones[i].copyWith(
          estado: estado,
          notaEstado: cleanNote,
          clearNotaEstado: cleanNote == null,
          matchActivo: estado != ApplicationStages.cerrada,
          updatedAt: DateTime.now(),
        );
      }
    }

    if (estado == ApplicationStages.cerrada) {
      _matches.removeWhere((m) => m.postulacionId == postulacionId);
    } else {
      for (var i = 0; i < _matches.length; i++) {
        if (_matches[i].postulacionId == postulacionId) {
          _matches[i] = _matches[i].copyWith(
            estadoPostulacion: estado,
            notaEstado: cleanNote,
            clearNotaEstado: cleanNote == null,
          );
        }
      }
    }
  }

  @override
  Future<List<MatchRecord>> obtenerMatchesUsuario({
    required String userId,
    required UserRole role,
    String? empresaId,
  }) async {
    _checkError();
    final filtered = _matches.where((m) {
      if (!m.activo) return false;
      if (role == UserRole.candidato) return m.usuarioId == userId;
      if (empresaId != null && m.vacante != null) {
        return m.vacante!.empresaId == empresaId;
      }
      return m.reclutadorId == userId;
    }).toList();

    filtered.sort((a, b) {
      if (a.createdAt == null && b.createdAt == null) return 0;
      if (a.createdAt == null) return 1;
      if (b.createdAt == null) return -1;
      return b.createdAt!.compareTo(a.createdAt!);
    });
    return filtered;
  }
}
