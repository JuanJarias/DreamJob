import '../../../auth/data/models/profiles_model.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../vacancies/data/models/vacancy_model.dart';
import '../../../vacancies/domain/entities/vacancy.dart';
import '../../domain/entities/application.dart';

/// Maps Supabase rows to [CandidateApplicationRecord].
abstract final class CandidateApplicationRecordModel {
  static CandidateApplicationRecord fromPostulacionMap(
    Map<String, dynamic> map,
  ) {
    Vacancy? parsedVacante;
    if (map['vacantes'] is Map<String, dynamic>) {
      parsedVacante = VacancyModel.fromMap(map['vacantes'] as Map<String, dynamic>);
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
}

/// Maps Supabase rows to [MatchRecord].
abstract final class MatchRecordModel {
  static MatchRecord fromMap(Map<String, dynamic> map) {
    Vacancy? parsedVacante;
    if (map['vacantes'] is Map<String, dynamic>) {
      parsedVacante = VacancyModel.fromMap(map['vacantes'] as Map<String, dynamic>);
    }

    CandidateProfile? parsedCandidate;
    if (map['usuarios'] is Map<String, dynamic>) {
      parsedCandidate = CandidateProfileModel.fromMap(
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
}

/// Maps Supabase rows to [EvaluationResult].
abstract final class EvaluationResultModel {
  static EvaluationResult fromMap(Map<String, dynamic> map) {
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
