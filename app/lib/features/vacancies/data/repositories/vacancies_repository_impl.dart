import '../../../../core/error/guard.dart';
import '../../../../core/error/supabase_error_mapper.dart';
import '../datasources/vacancies_remote_data_source.dart';
import '../../domain/entities/vacancy.dart';
import '../../domain/repositories/vacancies_repository.dart';

class VacanciesRepositoryImpl implements VacanciesRepository {
  VacanciesRepositoryImpl(this._dataSource);

  final VacanciesRemoteDataSource _dataSource;

  @override
  Future<List<Technology>> getTechnologyCatalog() {
    return guardFailure(
      () => _dataSource.obtenerCatalogoTecnologias(),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<Vacancy> createVacancy({
    required Vacancy vacancy,
    required List<String> technologyIds,
  }) {
    return guardFailure(
      () => _dataSource.crearVacante(
        vacante: vacancy,
        tecnologiaIds: technologyIds,
      ),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<Vacancy> updateVacancy({
    required Vacancy vacancy,
    required List<String> technologyIds,
  }) {
    return guardFailure(
      () => _dataSource.actualizarVacante(
        vacante: vacancy,
        tecnologiaIds: technologyIds,
      ),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<List<Vacancy>> getCompanyVacancies(String companyId) {
    return guardFailure(
      () => _dataSource.obtenerVacantesEmpresa(companyId),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<List<Vacancy>> getActiveVacancies() {
    return guardFailure(
      () => _dataSource.obtenerVacantesActivas(),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<Vacancy?> getVacancyById(String id) {
    return guardFailure(
      () => _dataSource.obtenerVacantePorId(id),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<Vacancy> changeVacancyStatus({
    required String vacancyId,
    required String newStatus,
  }) {
    return guardFailure(
      () => _dataSource.cambiarEstadoVacante(
        vacanteId: vacancyId,
        nuevoEstado: newStatus,
      ),
      SupabaseErrorMapper.describe,
    );
  }
}
