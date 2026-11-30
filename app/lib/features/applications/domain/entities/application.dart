import '../../../auth/domain/entities/profiles.dart';
import '../../../swipes/domain/entities/swipe.dart';
import '../../../vacancies/domain/entities/vacancy.dart';

class ApplicationStages {
  const ApplicationStages._();

  static const String enRevision = 'en_revision';
  static const String matchConfirmado = 'match_confirmado';
  static const String enEntrevista = 'en_entrevista';
  static const String cerrada = 'cerrada';

  static const List<String> all = [
    enRevision,
    matchConfirmado,
    enEntrevista,
    cerrada,
  ];

  static const List<String> recruiterEditable = [
    matchConfirmado,
    enEntrevista,
    cerrada,
  ];
}

class CandidateApplicationRecord {
  final String id;
  final String? swipeId;
  final String usuarioId;
  final String vacanteId;
  final String? matchId;
  final bool matchActivo;
  final String estado;
  final String? notaEstado;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? matchConfirmadoEn;
  final DateTime? enEntrevistaEn;
  final DateTime? cerradaEn;
  final Vacancy? vacante;
  final String? recruiterName;
  final String? recruiterEmail;

  const CandidateApplicationRecord({
    required this.id,
    this.swipeId,
    required this.usuarioId,
    required this.vacanteId,
    this.matchId,
    this.matchActivo = false,
    this.estado = ApplicationStages.enRevision,
    this.notaEstado,
    this.createdAt,
    this.updatedAt,
    this.matchConfirmadoEn,
    this.enEntrevistaEn,
    this.cerradaEn,
    this.vacante,
    this.recruiterName,
    this.recruiterEmail,
  });

  bool get isMatchActivo =>
      matchId != null && matchActivo && estado != ApplicationStages.cerrada;

  factory CandidateApplicationRecord.fromSwipeFallback(SwipeRecord swipe) {
    return CandidateApplicationRecord(
      id: 'swipe-${swipe.id}',
      swipeId: swipe.id,
      usuarioId: swipe.usuarioId,
      vacanteId: swipe.vacanteId,
      estado: ApplicationStages.enRevision,
      createdAt: swipe.createdAt,
      updatedAt: swipe.createdAt,
      vacante: swipe.vacante,
    );
  }

  CandidateApplicationRecord copyWith({
    String? id,
    String? swipeId,
    String? usuarioId,
    String? vacanteId,
    String? matchId,
    bool? matchActivo,
    String? estado,
    String? notaEstado,
    bool clearNotaEstado = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? matchConfirmadoEn,
    DateTime? enEntrevistaEn,
    DateTime? cerradaEn,
    Vacancy? vacante,
    String? recruiterName,
    String? recruiterEmail,
  }) {
    return CandidateApplicationRecord(
      id: id ?? this.id,
      swipeId: swipeId ?? this.swipeId,
      usuarioId: usuarioId ?? this.usuarioId,
      vacanteId: vacanteId ?? this.vacanteId,
      matchId: matchId ?? this.matchId,
      matchActivo: matchActivo ?? this.matchActivo,
      estado: estado ?? this.estado,
      notaEstado: clearNotaEstado ? null : (notaEstado ?? this.notaEstado),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      matchConfirmadoEn: matchConfirmadoEn ?? this.matchConfirmadoEn,
      enEntrevistaEn: enEntrevistaEn ?? this.enEntrevistaEn,
      cerradaEn: cerradaEn ?? this.cerradaEn,
      vacante: vacante ?? this.vacante,
      recruiterName: recruiterName ?? this.recruiterName,
      recruiterEmail: recruiterEmail ?? this.recruiterEmail,
    );
  }
}

class VacancyApplicantRecord {
  final String swipeId;
  final String vacanteId;
  final Vacancy? vacante;
  final CandidateProfile candidate;
  final DateTime? appliedAt;
  final String? postulacionId;
  final String? matchId;
  final bool matchActivo;
  final String? revisadoPor;
  final String estado;
  final String? notaEstado;
  final DateTime? updatedAt;

  const VacancyApplicantRecord({
    required this.swipeId,
    required this.vacanteId,
    this.vacante,
    required this.candidate,
    this.appliedAt,
    this.postulacionId,
    this.matchId,
    this.matchActivo = false,
    this.revisadoPor,
    this.estado = ApplicationStages.enRevision,
    this.notaEstado,
    this.updatedAt,
  });

  bool get isPendiente =>
      revisadoPor == null &&
      matchId == null &&
      estado == ApplicationStages.enRevision;

  VacancyApplicantRecord copyWith({
    String? swipeId,
    String? vacanteId,
    Vacancy? vacante,
    CandidateProfile? candidate,
    DateTime? appliedAt,
    String? postulacionId,
    String? matchId,
    bool? matchActivo,
    String? revisadoPor,
    String? estado,
    String? notaEstado,
    bool clearNotaEstado = false,
    DateTime? updatedAt,
  }) {
    return VacancyApplicantRecord(
      swipeId: swipeId ?? this.swipeId,
      vacanteId: vacanteId ?? this.vacanteId,
      vacante: vacante ?? this.vacante,
      candidate: candidate ?? this.candidate,
      appliedAt: appliedAt ?? this.appliedAt,
      postulacionId: postulacionId ?? this.postulacionId,
      matchId: matchId ?? this.matchId,
      matchActivo: matchActivo ?? this.matchActivo,
      revisadoPor: revisadoPor ?? this.revisadoPor,
      estado: estado ?? this.estado,
      notaEstado: clearNotaEstado ? null : (notaEstado ?? this.notaEstado),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class MatchRecord {
  final String id;
  final String usuarioId;
  final String vacanteId;
  final String reclutadorId;
  final bool activo;
  final DateTime? createdAt;
  final String? postulacionId;
  final String estadoPostulacion;
  final String? notaEstado;
  final Vacancy? vacante;
  final CandidateProfile? candidate;
  final String? recruiterName;
  final String? recruiterEmail;

  const MatchRecord({
    required this.id,
    required this.usuarioId,
    required this.vacanteId,
    required this.reclutadorId,
    this.activo = true,
    this.createdAt,
    this.postulacionId,
    this.estadoPostulacion = ApplicationStages.matchConfirmado,
    this.notaEstado,
    this.vacante,
    this.candidate,
    this.recruiterName,
    this.recruiterEmail,
  });

  String? counterpartEmailFor(UserRole role) {
    return role == UserRole.candidato ? recruiterEmail : candidate?.email;
  }

  MatchRecord copyWith({
    String? id,
    String? usuarioId,
    String? vacanteId,
    String? reclutadorId,
    bool? activo,
    DateTime? createdAt,
    String? postulacionId,
    String? estadoPostulacion,
    String? notaEstado,
    bool clearNotaEstado = false,
    Vacancy? vacante,
    CandidateProfile? candidate,
    String? recruiterName,
    String? recruiterEmail,
  }) {
    return MatchRecord(
      id: id ?? this.id,
      usuarioId: usuarioId ?? this.usuarioId,
      vacanteId: vacanteId ?? this.vacanteId,
      reclutadorId: reclutadorId ?? this.reclutadorId,
      activo: activo ?? this.activo,
      createdAt: createdAt ?? this.createdAt,
      postulacionId: postulacionId ?? this.postulacionId,
      estadoPostulacion: estadoPostulacion ?? this.estadoPostulacion,
      notaEstado: clearNotaEstado ? null : (notaEstado ?? this.notaEstado),
      vacante: vacante ?? this.vacante,
      candidate: candidate ?? this.candidate,
      recruiterName: recruiterName ?? this.recruiterName,
      recruiterEmail: recruiterEmail ?? this.recruiterEmail,
    );
  }
}

class EvaluationResult {
  final String? matchId;
  final String postulacionId;
  final String estado;
  final bool aprobado;

  const EvaluationResult({
    this.matchId,
    required this.postulacionId,
    required this.estado,
    required this.aprobado,
  });

}

