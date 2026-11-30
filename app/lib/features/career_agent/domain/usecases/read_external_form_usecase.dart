import '../entities/form_automation.dart';
import '../repositories/form_automation_repository.dart';

/// Opens an external application form and lists its questions.
class ReadExternalFormUseCase {
  const ReadExternalFormUseCase(this._repository);

  final FormAutomationRepository _repository;

  Future<ExternalForm> call(String url) {
    return _repository.readForm(url.trim());
  }
}
