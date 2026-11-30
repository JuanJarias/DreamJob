import '../../domain/entities/career_agent.dart';

/// Maps Supabase rows to [TailoredDocuments].
abstract final class TailoredDocumentsModel {
  static TailoredDocuments fromMap(Map<String, dynamic> map) {
    return TailoredDocuments(
      resume: map['resume'] as String,
      coverLetter: map['cover_letter'] as String,
      highlightedKeywords: ((map['highlighted_keywords'] as List?) ?? const [])
          .whereType<String>()
          .toList(),
    );
  }
}

/// Maps Supabase rows to [FrequentAnswer].
abstract final class FrequentAnswerModel {
  static FrequentAnswer fromMap(Map<String, dynamic> map) {
    return FrequentAnswer(
      id: map['id'] as String,
      question: map['pregunta'] as String,
      answer: map['respuesta'] as String,
    );
  }
}

/// Maps Supabase rows to [AtsLogEntry].
abstract final class AtsLogEntryModel {
  static AtsLogEntry fromMap(Map<String, dynamic> map) {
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
