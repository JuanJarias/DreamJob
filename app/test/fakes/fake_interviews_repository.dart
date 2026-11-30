import 'package:dreamjob/features/applications/domain/entities/application.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/interviews/data/datasources/interviews_remote_data_source.dart';
import 'package:dreamjob/features/interviews/domain/entities/interview.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';
import 'fake_applications_repository.dart';

/// Implementación en memoria de [InterviewsRemoteDataSource] para pruebas unitarias y de widgets.
class FakeInterviewsRepository implements InterviewsRemoteDataSource {
  FakeInterviewsRepository({
    List<InterviewRecord>? entrevistasIniciales,
    this.applicationsRepository,
    Map<String, MatchRecord>? matchesSeed,
  })  : _entrevistas =
            List<InterviewRecord>.from(entrevistasIniciales ?? const []),
        _matchesSeed = Map<String, MatchRecord>.from(matchesSeed ?? const {});

  final List<InterviewRecord> _entrevistas;
  final FakeApplicationsRepository? applicationsRepository;
  final Map<String, MatchRecord> _matchesSeed;
  int _seq = 1;

  bool shouldThrow = false;
  Object? errorToThrow;

  bool programarLlamado = false;
  bool reprogramarLlamado = false;
  bool cancelarLlamado = false;
  bool marcarRealizadaLlamado = false;
  bool guardarNotaLlamado = false;

  void seedEntrevista(InterviewRecord record) {
    _entrevistas.add(record);
  }

  void seedMatchContext(MatchRecord match) {
    _matchesSeed[match.id] = match;
  }

  void _checkError() {
    if (shouldThrow) {
      throw errorToThrow ??
          Exception('Error simulado en FakeInterviewsRepository');
    }
  }

  @override
  Future<List<InterviewRecord>> obtenerEntrevistasUsuario({
    required String userId,
    required UserRole role,
    String? empresaId,
  }) async {
    _checkError();
    final list = _entrevistas.where((e) {
      if (role == UserRole.candidato) return e.usuarioId == userId;
      if (empresaId != null && e.vacante != null) {
        return e.vacante!.empresaId == empresaId;
      }
      return e.reclutadorId == userId;
    }).toList();
    list.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
    return list;
  }

  @override
  Future<InterviewRecord> programarEntrevista({
    required String matchId,
    String? postulacionId,
    required String etapa,
    required DateTime fechaHora,
    required String modalidad,
    required String detalleAcceso,
    String? notasPreparacion,
  }) async {
    _checkError();
    programarLlamado = true;

    final match = _matchesSeed[matchId];
    final effectivePostId = postulacionId ?? match?.postulacionId;
    final now = DateTime.now();

    final record = InterviewRecord(
      id: 'ent-${_seq++}',
      matchId: matchId,
      postulacionId: effectivePostId,
      vacanteId: match?.vacanteId ?? 'vac-1',
      usuarioId: match?.usuarioId ?? 'cand-1',
      reclutadorId: match?.reclutadorId ?? 'rec-1',
      etapa: etapa,
      fechaHora: fechaHora,
      modalidad: modalidad,
      detalleAcceso: detalleAcceso,
      notasPreparacion: notasPreparacion,
      estado: InterviewStatuses.programada,
      createdAt: now,
      updatedAt: now,
      vacante: match?.vacante,
      candidate: match?.candidate,
      recruiterName: match?.recruiterName,
      recruiterEmail: match?.recruiterEmail,
    );

    _entrevistas.add(record);

    if (applicationsRepository != null && effectivePostId != null) {
      await applicationsRepository!.actualizarEstadoPostulacion(
        postulacionId: effectivePostId,
        estado: ApplicationStages.enEntrevista,
        nota: null,
      );
    }

    return record;
  }

  @override
  Future<InterviewRecord> reprogramarEntrevista({
    required String entrevistaId,
    required String etapa,
    required DateTime fechaHora,
    required String modalidad,
    required String detalleAcceso,
    String? notasPreparacion,
  }) async {
    _checkError();
    reprogramarLlamado = true;

    final idx = _entrevistas.indexWhere((e) => e.id == entrevistaId);
    if (idx == -1) {
      throw Exception('La entrevista no existe');
    }

    final updated = _entrevistas[idx].copyWith(
      etapa: etapa,
      fechaHora: fechaHora,
      modalidad: modalidad,
      detalleAcceso: detalleAcceso,
      notasPreparacion: notasPreparacion,
      clearNotasPreparacion: notasPreparacion == null,
      updatedAt: DateTime.now(),
    );
    _entrevistas[idx] = updated;
    return updated;
  }

  @override
  Future<InterviewRecord> cancelarEntrevista({
    required String entrevistaId,
    required String motivo,
  }) async {
    _checkError();
    cancelarLlamado = true;

    final idx = _entrevistas.indexWhere((e) => e.id == entrevistaId);
    if (idx == -1) {
      throw Exception('La entrevista no existe');
    }

    final updated = _entrevistas[idx].copyWith(
      estado: InterviewStatuses.cancelada,
      motivoCancelacion: motivo,
      updatedAt: DateTime.now(),
    );
    _entrevistas[idx] = updated;
    return updated;
  }

  @override
  Future<InterviewRecord> marcarEntrevistaRealizada({
    required String entrevistaId,
  }) async {
    _checkError();
    marcarRealizadaLlamado = true;

    final idx = _entrevistas.indexWhere((e) => e.id == entrevistaId);
    if (idx == -1) {
      throw Exception('La entrevista no existe');
    }

    final updated = _entrevistas[idx].copyWith(
      estado: InterviewStatuses.realizada,
      updatedAt: DateTime.now(),
    );
    _entrevistas[idx] = updated;
    return updated;
  }

  @override
  Future<InterviewRecord> guardarNotaCandidato({
    required String entrevistaId,
    required String nota,
  }) async {
    _checkError();
    guardarNotaLlamado = true;

    final idx = _entrevistas.indexWhere((e) => e.id == entrevistaId);
    if (idx == -1) {
      throw Exception('La entrevista no existe');
    }

    final updated = _entrevistas[idx].copyWith(
      notaCandidato: nota,
      updatedAt: DateTime.now(),
    );
    _entrevistas[idx] = updated;
    return updated;
  }

  Vacancy? findVacancy(String id) => _matchesSeed[id]?.vacante;
}
