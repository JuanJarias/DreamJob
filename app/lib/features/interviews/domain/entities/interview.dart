import 'package:flutter/material.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../../core/presentation/theme.dart';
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

class InterviewStatusMeta {
  final String code;
  final String label;
  final Color fg;
  final Color bg;
  final Color border;
  final IconData icon;

  const InterviewStatusMeta({
    required this.code,
    required this.label,
    required this.fg,
    required this.bg,
    required this.border,
    required this.icon,
  });
}

class InterviewStatuses {
  const InterviewStatuses._();

  static const String programada = 'programada';
  static const String realizada = 'realizada';
  static const String cancelada = 'cancelada';

  static final Map<String, InterviewStatusMeta> _meta = {
    programada: InterviewStatusMeta(
      code: programada,
      label: 'Programada',
      fg: DjColors.navy,
      bg: DjColors.tint,
      border: DjColors.blue.withValues(alpha: 0.3),
      icon: Icons.event_available_outlined,
    ),
    realizada: InterviewStatusMeta(
      code: realizada,
      label: 'Realizada',
      fg: DjColors.green,
      bg: DjColors.greenBg,
      border: DjColors.green.withValues(alpha: 0.3),
      icon: Icons.check_circle_outline,
    ),
    cancelada: const InterviewStatusMeta(
      code: cancelada,
      label: 'Cancelada',
      fg: DjColors.errorInk,
      bg: DjColors.errorBg,
      border: DjColors.errorLine,
      icon: Icons.cancel_outlined,
    ),
  };

  static InterviewStatusMeta metaFor(String estado) {
    return _meta[estado] ?? _meta[programada]!;
  }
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

  factory InterviewRecord.fromMap(Map<String, dynamic> map) {
    Vacancy? parsedVacante;
    if (map['vacantes'] is Map<String, dynamic>) {
      parsedVacante = Vacancy.fromMap(map['vacantes'] as Map<String, dynamic>);
    }

    CandidateProfile? parsedCandidate;
    if (map['usuarios'] is Map<String, dynamic>) {
      parsedCandidate = CandidateProfile.fromMap(
        map['usuarios'] as Map<String, dynamic>,
      );
    }

    String? parsedRecName;
    String? parsedRecEmail;
    if (map['reclutadores'] is Map<String, dynamic>) {
      final rec = map['reclutadores'] as Map<String, dynamic>;
      parsedRecName = rec['nombre'] as String?;
      parsedRecEmail = rec['email'] as String?;
    }

    final rawFecha = _parseDate(map['fecha_hora']) ?? DateTime.now();

    return InterviewRecord(
      id: map['id'] as String,
      matchId: map['match_id'] as String,
      postulacionId: map['postulacion_id'] as String?,
      vacanteId: map['vacante_id'] as String,
      usuarioId: map['usuario_id'] as String,
      reclutadorId: map['reclutador_id'] as String,
      etapa: map['etapa'] as String? ?? InterviewStages.llamadaInicial,
      fechaHora: rawFecha.toLocal(),
      modalidad: map['modalidad'] as String? ?? InterviewModalities.virtual,
      detalleAcceso: map['detalle_acceso'] as String? ?? '',
      notasPreparacion: map['notas_preparacion'] as String?,
      estado: map['estado'] as String? ?? InterviewStatuses.programada,
      motivoCancelacion: map['motivo_cancelacion'] as String?,
      notaCandidato: map['nota_candidato'] as String?,
      createdAt: _parseDate(map['created_at'])?.toLocal(),
      updatedAt: _parseDate(map['updated_at'])?.toLocal(),
      vacante: parsedVacante,
      candidate: parsedCandidate,
      recruiterName: parsedRecName,
      recruiterEmail: parsedRecEmail,
    );
  }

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

  static DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
