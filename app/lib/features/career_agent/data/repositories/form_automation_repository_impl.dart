import 'dart:async';

import '../../../../core/error/guard.dart';
import '../../../../core/error/supabase_error_mapper.dart';
import '../../domain/entities/form_automation.dart';
import '../../domain/repositories/form_automation_repository.dart';
import '../datasources/form_automation_remote_data_source.dart';
import '../form_filler_exception.dart';

class FormAutomationRepositoryImpl implements FormAutomationRepository {
  FormAutomationRepositoryImpl(this._dataSource);

  final FormAutomationRemoteDataSource _dataSource;

  @override
  Future<ExternalForm> readForm(String url) {
    return guardFailure(() => _dataSource.readForm(url), _describe);
  }

  @override
  Future<FormFillReport> fillForm({
    required String url,
    required List<FieldAnswer> answers,
  }) {
    return guardFailure(
      () => _dataSource.fillForm(url: url, answers: answers),
      _describe,
    );
  }

  static String? _describe(Object error) {
    if (error is FormFillerException) return error.message;
    if (error is TimeoutException) {
      return 'El navegador tardó demasiado en abrir el formulario, intenta de nuevo';
    }
    return SupabaseErrorMapper.describe(error);
  }
}
