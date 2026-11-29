import '../../vacancies/data/vacancies_error_mapper.dart';
import '../data/models.dart';

String mapAgentError(Object error, {required String fallback}) {
  if (error is CareerAgentException) return error.message;
  return VacanciesErrorMapper.map(error, fallback: fallback);
}
