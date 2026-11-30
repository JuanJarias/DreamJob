import '../../../auth/domain/entities/profiles.dart';
import '../../../vacancies/domain/entities/vacancy.dart';

class InterviewStages {
  const InterviewStages._();

  static const String llamadaInicial = 'Llamada inicial';
  static const String entrevistaTecnica = 'Entrevista técnica';
  static const String entrevistaFinal = 'Entrevista final';

  static const List<String> values = [
    llamadaInicial,
    entrevistaTecnica,
    entrevistaFinal,
  ];
}

class InterviewModalities {
  const InterviewModalities._();

  static const String virtual = 'Virtual';
  static const String presencial = 'Presencial';

  static const List<String> values = [virtual, presencial];
}

class InterviewStatuses {
  const InterviewStatuses._();

  static const String programada = 'programada';
  static const String realizada = 'realizada';
  static const String cancelada = 'cancelada';
}

class InterviewRecord {
  final String id;
  final String matchId;
  final String? postulacionId;
  final String vacanteId;
  final String usuarioId;
  final String reclutadorId;
  final String etapa;
  final DateTime fechaHora;
  final String modalidad;
  final String detalleAcceso;
  final String? notasPreparacion;
  final String estado;
  final String? motivoCancelacion;
  final String? notaCandidato;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final Vacancy? vacante;
  final CandidateProfile? candidate;
  final String? recruiterName;
  final String? recruiterEmail;

  const InterviewRecord({
    required this.id,
    required this.matchId,
    this.postulacionId,
    required this.vacanteId,
    required this.usuarioId,
    required this.reclutadorId,
    required this.etapa,
    required this.fechaHora,
    required this.modalidad,
    required this.detalleAcceso,
    this.notasPreparacion,
    this.estado = InterviewStatuses.programada,
    this.motivoCancelacion,
    this.notaCandidato,
    this.createdAt,
    this.updatedAt,
    this.vacante,
    this.candidate,
    this.recruiterName,
    this.recruiterEmail,
  });

  bool get isProgramada => estado == InterviewStatuses.programada;
  bool get isRealizada => estado == InterviewStatuses.realizada;
  bool get isCancelada => estado == InterviewStatuses.cancelada;

  InterviewRecord copyWith({
    String? id,
    String? matchId,
    String? postulacionId,
    String? vacanteId,
    String? usuarioId,
    String? reclutadorId,
    String? etapa,
    DateTime? fechaHora,
    String? modalidad,
    String? detalleAcceso,
    String? notasPreparacion,
    bool clearNotasPreparacion = false,
    String? estado,
    String? motivoCancelacion,
    bool clearMotivoCancelacion = false,
    String? notaCandidato,
    bool clearNotaCandidato = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    Vacancy? vacante,
    CandidateProfile? candidate,
    String? recruiterName,
    String? recruiterEmail,
  }) {
    return InterviewRecord(
      id: id ?? this.id,
      matchId: matchId ?? this.matchId,
      postulacionId: postulacionId ?? this.postulacionId,
      vacanteId: vacanteId ?? this.vacanteId,
      usuarioId: usuarioId ?? this.usuarioId,
      reclutadorId: reclutadorId ?? this.reclutadorId,
      etapa: etapa ?? this.etapa,
      fechaHora: fechaHora ?? this.fechaHora,
      modalidad: modalidad ?? this.modalidad,
      detalleAcceso: detalleAcceso ?? this.detalleAcceso,
      notasPreparacion: clearNotasPreparacion
          ? null
          : (notasPreparacion ?? this.notasPreparacion),
      estado: estado ?? this.estado,
      motivoCancelacion: clearMotivoCancelacion
          ? null
          : (motivoCancelacion ?? this.motivoCancelacion),
      notaCandidato: clearNotaCandidato
          ? null
          : (notaCandidato ?? this.notaCandidato),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      vacante: vacante ?? this.vacante,
      candidate: candidate ?? this.candidate,
      recruiterName: recruiterName ?? this.recruiterName,
      recruiterEmail: recruiterEmail ?? this.recruiterEmail,
    );
  }

}
