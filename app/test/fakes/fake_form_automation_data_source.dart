import 'dart:typed_data';

import 'package:dreamjob/features/career_agent/data/datasources/form_automation_remote_data_source.dart';
import 'package:dreamjob/features/career_agent/data/form_filler_exception.dart';
import 'package:dreamjob/features/career_agent/domain/entities/form_automation.dart';

/// In-memory stand-in for the Playwright worker.
class FakeFormAutomationDataSource implements FormAutomationRemoteDataSource {
  FakeFormAutomationDataSource({List<ExternalFormField>? fields})
    : fields =
          fields ??
          const [
            ExternalFormField(index: 0, label: 'Nombre completo', type: 'text'),
            ExternalFormField(
              index: 2,
              label: '¿Tienes disponibilidad inmediata?',
              type: 'radio',
              options: ['Sí', 'No'],
            ),
          ];

  final List<ExternalFormField> fields;
  FormFillerException? errorToThrow;
  List<FieldAnswer>? lastAnswers;

  @override
  Future<ExternalForm> readForm(String url) async {
    if (errorToThrow != null) throw errorToThrow!;
    return ExternalForm(
      url: url,
      title: 'Formulario de prueba',
      fields: fields,
    );
  }

  @override
  Future<FormFillReport> fillForm({
    required String url,
    required List<FieldAnswer> answers,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastAnswers = answers;
    return FormFillReport(
      url: url,
      results: [
        for (final a in answers)
          FieldFillResult(
            index: a.index,
            label: fields.firstWhere((f) => f.index == a.index).label,
            value: a.value,
            filled: true,
          ),
      ],
      screenshot: Uint8List(0),
    );
  }
}
