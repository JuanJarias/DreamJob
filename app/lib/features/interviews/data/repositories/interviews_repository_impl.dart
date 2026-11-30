import '../../../../core/error/guard.dart';
import '../../../../core/error/supabase_error_mapper.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../datasources/interviews_remote_data_source.dart';
import '../../domain/entities/interview.dart';
import '../../domain/repositories/interviews_repository.dart';

class InterviewsRepositoryImpl implements InterviewsRepository {
  InterviewsRepositoryImpl(this._dataSource);

  final InterviewsRemoteDataSource _dataSource;

  @override
  Future<List<InterviewRecord>> getUserInterviews({
    required String userId,
    required UserRole role,
    String? companyId,
  }) {
    return guardFailure(
      () => _dataSource.obtenerEntrevistasUsuario(
        userId: userId,
        role: role,
        empresaId: companyId,
      ),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<InterviewRecord> scheduleInterview({
    required String matchId,
    String? applicationId,
    required String stage,
    required DateTime dateTime,
    required String modality,
    required String accessDetail,
    String? preparationNotes,
  }) {
    return guardFailure(
      () => _dataSource.programarEntrevista(
        matchId: matchId,
        postulacionId: applicationId,
        etapa: stage,
        fechaHora: dateTime,
        modalidad: modality,
        detalleAcceso: accessDetail,
        notasPreparacion: preparationNotes,
      ),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<InterviewRecord> rescheduleInterview({
    required String interviewId,
    required String stage,
    required DateTime dateTime,
    required String modality,
    required String accessDetail,
    String? preparationNotes,
  }) {
    return guardFailure(
      () => _dataSource.reprogramarEntrevista(
        entrevistaId: interviewId,
        etapa: stage,
        fechaHora: dateTime,
        modalidad: modality,
        detalleAcceso: accessDetail,
        notasPreparacion: preparationNotes,
      ),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<InterviewRecord> cancelInterview({
    required String interviewId,
    required String reason,
  }) {
    return guardFailure(
      () => _dataSource.cancelarEntrevista(
        entrevistaId: interviewId,
        motivo: reason,
      ),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<InterviewRecord> markInterviewCompleted({
    required String interviewId,
  }) {
    return guardFailure(
      () => _dataSource.marcarEntrevistaRealizada(entrevistaId: interviewId),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<InterviewRecord> saveCandidateNote({
    required String interviewId,
    required String note,
  }) {
    return guardFailure(
      () => _dataSource.guardarNotaCandidato(
        entrevistaId: interviewId,
        nota: note,
      ),
      SupabaseErrorMapper.describe,
    );
  }
}
