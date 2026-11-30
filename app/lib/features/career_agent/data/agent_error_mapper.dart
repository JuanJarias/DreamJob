import '../../../core/error/supabase_error_mapper.dart';
import 'career_agent_exception.dart';

String? describeAgentError(Object error) {
  if (error is CareerAgentException) return error.message;
  return SupabaseErrorMapper.describe(error);
}
