import 'dart:convert';
import '../../domain/entities/form_automation.dart';

/// Maps the form-filler worker responses to entities.
abstract final class FormAutomationModel {
  static ExternalForm formFromJson(Map<String, dynamic> json) {
    return ExternalForm(
      url: json['url'] as String,
      title: json['title'] as String? ?? '',
      fields: (json['fields'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(
            (f) => ExternalFormField(
              index: f['index'] as int,
              label: f['label'] as String,
              type: f['type'] as String,
              required: f['required'] as bool? ?? false,
              options: (f['options'] as List<dynamic>? ?? const [])
                  .cast<String>(),
            ),
          )
          .toList(),
    );
  }

  static FormFillReport reportFromJson(Map<String, dynamic> json) {
    final screenshot = json['screenshot'] as String;
    return FormFillReport(
      url: json['url'] as String,
      results: (json['results'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(
            (r) => FieldFillResult(
              index: r['index'] as int,
              label: r['label'] as String? ?? '',
              value: r['value'] as String? ?? '',
              filled: r['status'] == 'filled',
              reason: r['reason'] as String?,
            ),
          )
          .toList(),
      screenshot: base64Decode(
        screenshot.substring(screenshot.indexOf(',') + 1),
      ),
    );
  }

  static List<Map<String, dynamic>> answersToJson(List<FieldAnswer> answers) {
    return [
      for (final a in answers) {'index': a.index, 'value': a.value},
    ];
  }
}
