import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/career_agent.dart';
import '../career_agent_exception.dart';
import '../models/career_agent_model.dart';

abstract class CareerAgentRemoteDataSource {
  Future<String?> fetchBaseResume(String userId);

  Future<void> saveBaseResume({required String userId, required String text});

  Future<TailoredDocuments> tailorDocuments(String vacancyId);

  /// Plain text of an uploaded PDF or .docx resume.
  Future<String> extractResumeText(List<int> bytes);

  Future<void> saveTailoredDocuments({
    required String userId,
    required String vacancyId,
    required TailoredDocuments documents,
    required int initialScore,
    required int finalScore,
    required List<String> covered,
    required List<String> missing,
  });

  /// One answer per question, in the same order.
  Future<List<String>> draftFormAnswers({
    String? vacancyId,
    required List<String> questions,
  });

  Future<List<FrequentAnswer>> fetchFrequentAnswers(String userId);

  Future<FrequentAnswer> saveFrequentAnswer({
    required String userId,
    String? id,
    required String question,
    required String answer,
  });

  Future<void> deleteFrequentAnswer(String id);

  Future<void> logAction({
    required String userId,
    String? vacancyId,
    required String action,
    Map<String, dynamic> detail = const {},
  });

  Future<List<AtsLogEntry>> fetchAtsLog(String userId);
}

class CareerAgentRemoteDataSourceImpl implements CareerAgentRemoteDataSource {
  CareerAgentRemoteDataSourceImpl({SupabaseClient? client})
    : _providedClient = client;

  final SupabaseClient? _providedClient;

  SupabaseClient get _client => _providedClient ?? Supabase.instance.client;

  static const String functionName = 'career-agent';

  @override
  Future<String?> fetchBaseResume(String userId) async {
    final response = await _client
        .from('usuarios')
        .select('hoja_vida_base')
        .eq('id', userId)
        .single();
    return response['hoja_vida_base'] as String?;
  }

  @override
  Future<void> saveBaseResume({
    required String userId,
    required String text,
  }) async {
    await _client
        .from('usuarios')
        .update({'hoja_vida_base': text})
        .eq('id', userId);
  }

  Future<Map<String, dynamic>> _invoke(Map<String, dynamic> body) async {
    try {
      final response = await _client.functions.invoke(functionName, body: body);
      return (response.data as Map).cast<String, dynamic>();
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['message'] is String) {
        throw CareerAgentException(
          details['error'] as String? ?? 'agent_error',
          details['message'] as String,
        );
      }
      if (e.status == 404) {
        throw const CareerAgentException(
          'agent_not_deployed',
          'El agente de IA aún no está desplegado en el servidor',
        );
      }
      rethrow;
    }
  }

  @override
  Future<TailoredDocuments> tailorDocuments(String vacancyId) async {
    final data = await _invoke({
      'action': 'tailor_documents',
      'vacancy_id': vacancyId,
    });
    return TailoredDocumentsModel.fromMap(data);
  }

  @override
  Future<String> extractResumeText(List<int> bytes) async {
    final data = await _invoke({
      'action': 'extract_resume',
      'file_base64': base64Encode(bytes),
    });
    return data['text'] as String? ?? '';
  }

  @override
  Future<void> saveTailoredDocuments({
    required String userId,
    required String vacancyId,
    required TailoredDocuments documents,
    required int initialScore,
    required int finalScore,
    required List<String> covered,
    required List<String> missing,
  }) async {
    await _client.from('documentos_adaptados').insert({
      'usuario_id': userId,
      'vacante_id': vacancyId,
      'hoja_vida': documents.resume,
      'carta': documents.coverLetter,
      'puntaje_ats_inicial': initialScore,
      'puntaje_ats': finalScore,
      'palabras_cubiertas': covered,
      'palabras_faltantes': missing,
    });
  }

  @override
  Future<List<String>> draftFormAnswers({
    String? vacancyId,
    required List<String> questions,
  }) async {
    final data = await _invoke({
      'action': 'answer_form',
      'vacancy_id': ?vacancyId,
      'questions': questions,
    });
    return ((data['answers'] as List?) ?? const [])
        .whereType<String>()
        .toList();
  }

  @override
  Future<List<FrequentAnswer>> fetchFrequentAnswers(String userId) async {
    final response = await _client
        .from('respuestas_frecuentes')
        .select()
        .eq('usuario_id', userId)
        .order('updated_at', ascending: false);
    return (response as List<dynamic>)
        .map(
          (item) => FrequentAnswerModel.fromMap(item as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<FrequentAnswer> saveFrequentAnswer({
    required String userId,
    String? id,
    required String question,
    required String answer,
  }) async {
    final Map<String, dynamic> response;
    if (id == null) {
      response = await _client
          .from('respuestas_frecuentes')
          .insert({
            'usuario_id': userId,
            'pregunta': question,
            'respuesta': answer,
          })
          .select()
          .single();
    } else {
      response = await _client
          .from('respuestas_frecuentes')
          .update({
            'pregunta': question,
            'respuesta': answer,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id)
          .select()
          .single();
    }
    return FrequentAnswerModel.fromMap(response);
  }

  @override
  Future<void> deleteFrequentAnswer(String id) async {
    await _client.from('respuestas_frecuentes').delete().eq('id', id);
  }

  @override
  Future<void> logAction({
    required String userId,
    String? vacancyId,
    required String action,
    Map<String, dynamic> detail = const {},
  }) async {
    await _client.from('bitacora_ats').insert({
      'usuario_id': userId,
      'vacante_id': vacancyId,
      'accion': action,
      'detalle': detail,
    });
  }

  @override
  Future<List<AtsLogEntry>> fetchAtsLog(String userId) async {
    final response = await _client
        .from('bitacora_ats')
        .select()
        .eq('usuario_id', userId)
        .order('created_at', ascending: false)
        .limit(100);
    return (response as List<dynamic>)
        .map((item) => AtsLogEntryModel.fromMap(item as Map<String, dynamic>))
        .toList();
  }
}
