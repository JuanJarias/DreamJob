import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../domain/entities/form_automation.dart';
import '../form_filler_exception.dart';
import '../models/form_automation_model.dart';

abstract class FormAutomationRemoteDataSource {
  Future<ExternalForm> readForm(String url);

  Future<FormFillReport> fillForm({
    required String url,
    required List<FieldAnswer> answers,
  });
}

class FormAutomationRemoteDataSourceImpl
    implements FormAutomationRemoteDataSource {
  FormAutomationRemoteDataSourceImpl({
    http.Client? client,
    String? Function()? accessToken,
    this._baseUrl = formFillerUrl,
  }) : _client = client ?? http.Client(),
       _accessToken = accessToken ?? _supabaseAccessToken;

  final http.Client _client;
  final String? Function() _accessToken;
  final String _baseUrl;

  static String? _supabaseAccessToken() =>
      Supabase.instance.client.auth.currentSession?.accessToken;

  @override
  Future<ExternalForm> readForm(String url) async {
    final json = await _post('/extract', {'url': url});
    return FormAutomationModel.formFromJson(json);
  }

  @override
  Future<FormFillReport> fillForm({
    required String url,
    required List<FieldAnswer> answers,
  }) async {
    final json = await _post('/fill', {
      'url': url,
      'answers': FormAutomationModel.answersToJson(answers),
    });
    return FormAutomationModel.reportFromJson(json);
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final token = _accessToken();
    if (token == null) {
      throw const FormFillerException(
        'unauthorized',
        'Debes iniciar sesión para usar el llenado automático',
      );
    }
    final response = await _client
        .post(
          Uri.parse('$_baseUrl$path'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 60));
    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      decoded = null;
    }
    if (response.statusCode != 200 || decoded is! Map<String, dynamic>) {
      final error = decoded is Map<String, dynamic> ? decoded : const {};
      throw FormFillerException(
        error['error'] as String? ?? 'http_${response.statusCode}',
        error['message'] as String? ??
            'El llenado automático falló, intenta de nuevo',
      );
    }
    return decoded;
  }
}
