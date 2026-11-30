import '../../../../core/error/guard.dart';
import '../../../../core/error/supabase_error_mapper.dart';
import '../datasources/applications_remote_data_source.dart';
import '../../domain/entities/application.dart';
import '../../domain/repositories/applications_repository.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../vacancies/domain/entities/vacancy.dart';

class ApplicationsRepositoryImpl implements ApplicationsRepository {
  ApplicationsRepositoryImpl(this._dataSource);

  final ApplicationsRemoteDataSource _dataSource;

  @override
  Future<List<CandidateApplicationRecord>> getCandidateApplications(
    String userId,
  ) {
    return guardFailure(
      () => _dataSource.obtenerPostulacionesCandidato(userId),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<List<VacancyApplicantRecord>> getVacancyApplicants(
    String vacancyId, {
    Vacancy? vacancy,
  }) {
    return guardFailure(
      () => _dataSource.obtenerPostulantesVacante(vacancyId, vacante: vacancy),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<EvaluationResult> evaluateApplicant({
    required String vacancyId,
    required String userId,
    required bool approved,
    String? note,
  }) {
    return guardFailure(
      () => _dataSource.evaluarPostulante(
        vacanteId: vacancyId,
        usuarioId: userId,
        aprobado: approved,
        nota: note,
      ),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<void> updateApplicationStatus({
    required String applicationId,
    required String status,
    String? note,
  }) {
    return guardFailure(
      () => _dataSource.actualizarEstadoPostulacion(
        postulacionId: applicationId,
        estado: status,
        nota: note,
      ),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<List<MatchRecord>> getUserMatches({
    required String userId,
    required UserRole role,
    String? companyId,
  }) {
    return guardFailure(
      () => _dataSource.obtenerMatchesUsuario(
        userId: userId,
        role: role,
        empresaId: companyId,
      ),
      SupabaseErrorMapper.describe,
    );
  }
}
