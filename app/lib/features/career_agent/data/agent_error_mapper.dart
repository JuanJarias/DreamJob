import '../../../core/error/supabase_error_mapper.dart';
import '../domain/entities/career_agent.dart';

String mapAgentError(Object error, {required String fallback}) {
  if (error is CareerAgentException) return error.message;
  return VacanciesErrorMapper.map(error, fallback: fallback);
}
