import '../entities/form_automation.dart';

abstract class FormAutomationRepository {
  /// Opens the form in a remote browser and lists its questions.
  Future<ExternalForm> readForm(String url);

  /// Writes the answers in the form without submitting it.
  Future<FormFillReport> fillForm({
    required String url,
    required List<FieldAnswer> answers,
  });
}
