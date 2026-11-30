import 'package:flutter/material.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../swipes/domain/entities/swipe.dart';
import '../../../../core/presentation/theme.dart';
import '../../../vacancies/domain/entities/vacancy.dart';

class ApplicationStageMeta {
  final String code;
  final String label;
  final Color fg;
  final Color bg;
  final Color border;
  final IconData icon;

  const ApplicationStageMeta({
    required this.code,
    required this.label,
    required this.fg,
    required this.bg,
    required this.border,
    required this.icon,
  });
}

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

  static final Map<String, ApplicationStageMeta> _meta = {
    enRevision: ApplicationStageMeta(
      code: enRevision,
      label: 'En revisión',
      fg: DjColors.sky,
      bg: DjColors.tint,
      border: DjColors.skySoft,
      icon: Icons.hourglass_top_outlined,
    ),
    matchConfirmado: ApplicationStageMeta(
      code: matchConfirmado,
      label: 'Match confirmado',
      fg: DjColors.green,
      bg: DjColors.greenBg,
      border: DjColors.green.withValues(alpha: 0.3),
      icon: Icons.handshake_outlined,
    ),
    enEntrevista: ApplicationStageMeta(
      code: enEntrevista,
      label: 'En entrevista',
      fg: DjColors.navy,
      bg: DjColors.tint,
      border: DjColors.blue.withValues(alpha: 0.3),
      icon: Icons.event_available_outlined,
    ),
    cerrada: ApplicationStageMeta(
      code: cerrada,
      label: 'Proceso cerrado',
      fg: DjColors.muted,
      bg: DjColors.wash,
      border: DjColors.line,
      icon: Icons.check_circle_outline,
    ),
  };

  static ApplicationStageMeta metaFor(String estado) {
    return _meta[estado] ?? _meta[enRevision]!;
  }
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
      matchId != null &&
      matchActivo &&
      estado != ApplicationStages.cerrada;

  factory CandidateApplicationRecord.fromPostulacionMap(
    Map<String, dynamic> map,
  ) {
    Vacancy? parsedVacante;
    if (map['vacantes'] is Map<String, dynamic>) {
      parsedVacante = Vacancy.fromMap(map['vacantes'] as Map<String, dynamic>);
    }

    String? parsedMatchId = map['match_id'] as String?;
    var parsedMatchActivo = false;
    DateTime? parsedMatchDate = _parseDate(map['match_confirmado_en']);
    String? parsedRecName;
    String? parsedRecEmail;

    if (map['matches'] is Map<String, dynamic>) {
      final matchMap = map['matches'] as Map<String, dynamic>;
      parsedMatchId ??= matchMap['id'] as String?;
      parsedMatchActivo = matchMap['activo'] as bool? ?? false;
      parsedMatchDate ??= _parseDate(matchMap['created_at']);
      if (matchMap['reclutadores'] is Map<String, dynamic>) {
        final rec = matchMap['reclutadores'] as Map<String, dynamic>;
        parsedRecName = rec['nombre'] as String?;
        parsedRecEmail = rec['email'] as String?;
      }
    }

    return CandidateApplicationRecord(
      id: map['id'] as String,
      usuarioId: map['usuario_id'] as String,
      vacanteId: map['vacante_id'] as String,
      matchId: parsedMatchId,
      matchActivo: parsedMatchActivo,
      estado: map['estado'] as String? ?? ApplicationStages.enRevision,
      notaEstado: map['nota_estado'] as String?,
      createdAt: _parseDate(map['created_at']),
      updatedAt: _parseDate(map['updated_at']),
      matchConfirmadoEn: parsedMatchDate,
      enEntrevistaEn: _parseDate(map['en_entrevista_en']),
      cerradaEn: _parseDate(map['cerrada_en']),
      vacante: parsedVacante,
      recruiterName: parsedRecName,
      recruiterEmail: parsedRecEmail,
    );
  }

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

  factory MatchRecord.fromMap(Map<String, dynamic> map) {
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

    String? parsedPostId;
    var parsedEstado = ApplicationStages.matchConfirmado;
    String? parsedNota;
    final postsRaw = map['postulaciones'];
    Map<String, dynamic>? postMap;
    if (postsRaw is List && postsRaw.isNotEmpty && postsRaw.first is Map) {
      postMap = Map<String, dynamic>.from(postsRaw.first as Map);
    } else if (postsRaw is Map<String, dynamic>) {
      postMap = postsRaw;
    }
    if (postMap != null) {
      parsedPostId = postMap['id'] as String?;
      parsedEstado =
          postMap['estado'] as String? ?? ApplicationStages.matchConfirmado;
      parsedNota = postMap['nota_estado'] as String?;
    }

    return MatchRecord(
      id: map['id'] as String,
      usuarioId: map['usuario_id'] as String,
      vacanteId: map['vacante_id'] as String,
      reclutadorId: map['reclutador_id'] as String,
      activo: map['activo'] as bool? ?? true,
      createdAt: _parseDate(map['created_at']),
      postulacionId: parsedPostId,
      estadoPostulacion: parsedEstado,
      notaEstado: parsedNota,
      vacante: parsedVacante,
      candidate: parsedCandidate,
      recruiterName: parsedRecName,
      recruiterEmail: parsedRecEmail,
    );
  }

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

  factory EvaluationResult.fromMap(Map<String, dynamic> map) {
    return EvaluationResult(
      matchId: map['match_id'] as String?,
      postulacionId: map['postulacion_id'] as String,
      estado: map['estado'] as String,
      aprobado: map['aprobado'] as bool? ?? false,
    );
  }
}

DateTime? _parseDate(dynamic value) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}
