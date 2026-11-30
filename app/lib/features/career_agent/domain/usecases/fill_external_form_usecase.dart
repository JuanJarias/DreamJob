import '../../../../core/error/failure.dart';
import '../entities/form_automation.dart';
import '../repositories/form_automation_repository.dart';

/// Writes the reviewed answers in the external form. Empty answers are left
/// out so the browser never overwrites a field with nothing.
class FillExternalFormUseCase {
  const FillExternalFormUseCase(this._repository);

  final FormAutomationRepository _repository;

  Future<FormFillReport> call({
    required String url,
    required List<FieldAnswer> answers,
  }) {
    final filled = answers.where((a) => a.value.trim().isNotEmpty).toList();
    if (filled.isEmpty) {
      throw const Failure('No hay respuestas para llenar el formulario');
    }
    return _repository.fillForm(url: url.trim(), answers: filled);
  }
}
