import '../../../auth/data/models/profiles_model.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../vacancies/data/models/vacancy_model.dart';
import '../../../vacancies/domain/entities/vacancy.dart';
import '../../domain/entities/interview.dart';

/// Maps Supabase rows to [InterviewRecord].
abstract final class InterviewRecordModel {
  static InterviewRecord fromMap(Map<String, dynamic> map) {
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

  static DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
