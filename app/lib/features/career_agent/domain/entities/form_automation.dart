import 'dart:typed_data';

/// A question found by the browser in an external application form.
class ExternalFormField {
  final int index;
  final String label;

  /// One of text, textarea, select or radio.
  final String type;
  final bool required;
  final List<String> options;

  const ExternalFormField({
    required this.index,
    required this.label,
    required this.type,
    this.required = false,
    this.options = const [],
  });
}

class ExternalForm {
  final String url;
  final String title;
  final List<ExternalFormField> fields;

  const ExternalForm({
    required this.url,
    required this.title,
    required this.fields,
  });
}

class FieldAnswer {
  final int index;
  final String value;

  const FieldAnswer({required this.index, required this.value});
}

class FieldFillResult {
  final int index;
  final String label;
  final String value;
  final bool filled;
  final String? reason;

  const FieldFillResult({
    required this.index,
    required this.label,
    required this.value,
    required this.filled,
    this.reason,
  });
}

/// What the browser wrote in the form, plus a screenshot of the page before
/// anything is submitted.
class FormFillReport {
  final String url;
  final List<FieldFillResult> results;
  final Uint8List screenshot;

  const FormFillReport({
    required this.url,
    required this.results,
    required this.screenshot,
  });

  int get filledCount => results.where((r) => r.filled).length;
}
