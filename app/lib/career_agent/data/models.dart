class TailoredDocuments {
  final String resume;
  final String coverLetter;
  final List<String> highlightedKeywords;

  const TailoredDocuments({
    required this.resume,
    required this.coverLetter,
    this.highlightedKeywords = const [],
  });

  factory TailoredDocuments.fromMap(Map<String, dynamic> map) {
    return TailoredDocuments(
      resume: map['resume'] as String,
      coverLetter: map['cover_letter'] as String,
      highlightedKeywords: ((map['highlighted_keywords'] as List?) ?? const [])
          .whereType<String>()
          .toList(),
    );
  }
}

class FrequentAnswer {
  final String id;
  final String question;
  final String answer;

  const FrequentAnswer({
    required this.id,
    required this.question,
    required this.answer,
  });

  factory FrequentAnswer.fromMap(Map<String, dynamic> map) {
    return FrequentAnswer(
      id: map['id'] as String,
      question: map['pregunta'] as String,
      answer: map['respuesta'] as String,
    );
  }
}

class AnswerSources {
  const AnswerSources._();

  static const String savedAnswer = 'banco';
  static const String agent = 'agente';
}

class FormAnswerDraft {
  final String question;
  final String answer;
  final String source;

  const FormAnswerDraft({
    required this.question,
    required this.answer,
    required this.source,
  });

  bool get needsInput => answer.contains('[Completar');

  FormAnswerDraft copyWith({String? answer}) {
    return FormAnswerDraft(
      question: question,
      answer: answer ?? this.answer,
      source: source,
    );
  }

  Map<String, dynamic> toLogMap() => {
    'pregunta': question,
    'respuesta': answer,
    'origen': source,
  };
}

class AtsLogActions {
  const AtsLogActions._();

  static const String documentsTailored = 'documentos_adaptados';
  static const String formFilled = 'formulario_diligenciado';
  static const String answerCopied = 'respuesta_copiada';
  static const String formSubmitted = 'formulario_enviado';

  static String label(String action) {
    switch (action) {
      case documentsTailored:
        return 'Hoja de vida y carta adaptadas';
      case formFilled:
        return 'Formulario diligenciado por el agente';
      case answerCopied:
        return 'Respuesta copiada';
      case formSubmitted:
        return 'Formulario marcado como enviado';
      default:
        return action;
    }
  }
}

class AtsLogEntry {
  final String id;
  final String action;
  final String? vacancyId;
  final Map<String, dynamic> detail;
  final DateTime? createdAt;

  const AtsLogEntry({
    required this.id,
    required this.action,
    this.vacancyId,
    this.detail = const {},
    this.createdAt,
  });

  factory AtsLogEntry.fromMap(Map<String, dynamic> map) {
    return AtsLogEntry(
      id: map['id'] as String,
      action: map['accion'] as String,
      vacancyId: map['vacante_id'] as String?,
      detail: (map['detalle'] as Map?)?.cast<String, dynamic>() ?? const {},
      createdAt: map['created_at'] == null
          ? null
          : DateTime.tryParse(map['created_at'] as String),
    );
  }
}

/// Error raised by the career agent Edge Function, already in Spanish.
class CareerAgentException implements Exception {
  final String code;
  final String message;

  const CareerAgentException(this.code, this.message);

  @override
  String toString() => 'CareerAgentException($code): $message';
}
