import 'dart:convert';

import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/career_agent/data/datasources/form_automation_remote_data_source.dart';
import 'package:dreamjob/features/career_agent/data/form_filler_exception.dart';
import 'package:dreamjob/features/career_agent/domain/entities/career_agent.dart';
import 'package:dreamjob/features/career_agent/domain/entities/form_automation.dart';
import 'package:dreamjob/features/career_agent/presentation/providers/form_agent_provider.dart';
import 'package:dreamjob/features/career_agent/presentation/providers/form_automation_provider.dart';
import 'package:dreamjob/features/career_agent/presentation/screens/form_autofill_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'fakes/fake_career_agent_repository.dart';
import 'fakes/fake_form_automation_data_source.dart';
import 'helpers/fake_auth_provider.dart';
import 'helpers/providers.dart';

void main() {
  group('#53 Form filler data source', () {
    test('Sends the session token and parses the form fields', () async {
      late http.Request sent;
      final dataSource = FormAutomationRemoteDataSourceImpl(
        accessToken: () => 'jwt-123',
        baseUrl: 'https://filler.test',
        client: MockClient((request) async {
          sent = request;
          return http.Response(
            jsonEncode({
              'url': 'https://empleos.test/form',
              'title': 'Postulación',
              'fields': [
                {
                  'index': 4,
                  'label': 'Años de experiencia',
                  'type': 'select',
                  'required': true,
                  'options': ['Menos de 1 año', 'Más de 3 años'],
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final form = await dataSource.readForm('https://empleos.test/form');

      expect(sent.url.toString(), 'https://filler.test/extract');
      expect(sent.headers['Authorization'], 'Bearer jwt-123');
      expect(form.fields.single.index, 4);
      expect(form.fields.single.options, ['Menos de 1 año', 'Más de 3 años']);
    });

    test('Decodes the screenshot of the filled form', () async {
      final dataSource = FormAutomationRemoteDataSourceImpl(
        accessToken: () => 'jwt-123',
        baseUrl: 'https://filler.test',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'url': 'https://empleos.test/form',
              'results': [
                {
                  'index': 0,
                  'label': 'Nombre',
                  'value': 'Carlos',
                  'status': 'filled',
                },
                {
                  'index': 1,
                  'label': 'Ciudad',
                  'value': '',
                  'status': 'skipped',
                  'reason': 'Sin respuesta',
                },
              ],
              'screenshot': 'data:image/jpeg;base64,${base64Encode([1, 2, 3])}',
            }),
            200,
          ),
        ),
      );

      final report = await dataSource.fillForm(
        url: 'https://empleos.test/form',
        answers: const [FieldAnswer(index: 0, value: 'Carlos')],
      );

      expect(report.filledCount, 1);
      expect(report.results.last.reason, 'Sin respuesta');
      expect(report.screenshot, [1, 2, 3]);
    });

    test('Surfaces the Spanish message sent by the worker', () {
      final dataSource = FormAutomationRemoteDataSourceImpl(
        accessToken: () => 'jwt-123',
        baseUrl: 'https://filler.test',
        client: MockClient(
          (_) async => http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'error': 'invalid_url',
                'message': 'Solo se pueden abrir formularios públicos',
              }),
            ),
            400,
          ),
        ),
      );

      expect(
        dataSource.readForm('http://localhost'),
        throwsA(
          isA<FormFillerException>().having(
            (e) => e.message,
            'message',
            'Solo se pueden abrir formularios públicos',
          ),
        ),
      );
    });

    test('Turns a non JSON error page into a readable error', () {
      final dataSource = FormAutomationRemoteDataSourceImpl(
        accessToken: () => 'jwt-123',
        baseUrl: 'https://filler.test',
        client: MockClient((_) async => http.Response('error code: 1042', 502)),
      );
      expect(
        dataSource.readForm('https://empleos.test/form'),
        throwsA(
          isA<FormFillerException>().having((e) => e.code, 'code', 'http_502'),
        ),
      );
    });

    test('Requires a signed-in user', () {
      final dataSource = FormAutomationRemoteDataSourceImpl(
        accessToken: () => null,
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      expect(
        dataSource.readForm('https://empleos.test/form'),
        throwsA(isA<FormFillerException>()),
      );
    });
  });

  group('#53 FormAutomationProvider', () {
    test('Reads the questions and fills only the reviewed answers', () async {
      final worker = FakeFormAutomationDataSource();
      final agentRepo = FakeCareerAgentRepository();
      final provider = buildFormAutomationProvider(
        automation: worker,
        careerAgent: agentRepo,
      );

      await provider.readForm('https://empleos.test/form');
      expect(
        provider.questionsText,
        'Nombre completo\n¿Tienes disponibilidad inmediata?',
      );

      final ok = await provider.fillForm(
        userId: 'cand-1',
        drafts: const [
          FormAnswerDraft(
            question: 'Nombre completo',
            answer: 'Carlos Demo',
            source: AnswerSources.savedAnswer,
          ),
          FormAnswerDraft(
            question: '¿Tienes disponibilidad inmediata?',
            answer: '[Completar: respuesta]',
            source: AnswerSources.agent,
          ),
        ],
      );

      expect(ok, isTrue);
      expect(worker.lastAnswers!.single.index, 0);
      expect(provider.report!.filledCount, 1);
      expect(agentRepo.log.last['action'], AtsLogActions.formAutofilled);
    });

    test('Shows the worker error and keeps the screen usable', () async {
      final worker = FakeFormAutomationDataSource()
        ..errorToThrow = const FormFillerException(
          'page_unreachable',
          'No pudimos abrir el formulario. Revisa el enlace.',
        );
      final provider = buildFormAutomationProvider(
        automation: worker,
        careerAgent: FakeCareerAgentRepository(),
      );

      expect(await provider.readForm('https://empleos.test/x'), isNull);
      expect(
        provider.error,
        'No pudimos abrir el formulario. Revisa el enlace.',
      );
      expect(provider.reading, isFalse);
    });
  });

  testWidgets('#53 Reads the demo form, drafts and fills it in the portal', (
    tester,
  ) async {
    final auth = FakeAuthProvider()
      ..setCandidate(
        nombre: 'Carlos Demo',
        email: 'carlos.demo@dreamjob.co',
        ciudad: 'Cali',
        candidateId: 'cand-1',
      );
    final agentRepo = FakeCareerAgentRepository();
    final worker = FakeFormAutomationDataSource();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<FormAgentProvider>(
            create: (_) => buildFormAgentProvider(repository: agentRepo),
          ),
          ChangeNotifierProvider<FormAutomationProvider>(
            create: (_) => buildFormAutomationProvider(
              automation: worker,
              careerAgent: agentRepo,
            ),
          ),
        ],
        child: const MaterialApp(home: FormAutofillScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_use_demo_form')));
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('field_form_url')))
          .controller!
          .text,
      endsWith('/demo'),
    );

    await tester.tap(find.byKey(const Key('btn_read_form')));
    await tester.pumpAndSettle();
    expect(
      find.text('Respuesta del agente para: Nombre completo'),
      findsOneWidget,
    );

    final fill = find.byKey(const Key('btn_autofill_form'));
    await tester.scrollUntilVisible(
      fill,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(fill);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('form_fill_report')), findsOneWidget);
    expect(find.text('Llenamos 2 de 2 campos'), findsOneWidget);
    expect(worker.lastAnswers!.map((a) => a.index), [0, 2]);
  });
}
