import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/career_agent/domain/services/ats_scorer.dart';
import 'package:dreamjob/features/career_agent/domain/services/faq_matcher.dart';
import 'package:dreamjob/features/career_agent/domain/entities/career_agent.dart';
import 'package:dreamjob/features/career_agent/data/career_agent_exception.dart';
import 'package:dreamjob/features/career_agent/presentation/screens/ats_log_screen.dart';
import 'package:dreamjob/features/career_agent/presentation/screens/form_autofill_screen.dart';
import 'package:dreamjob/features/career_agent/presentation/screens/tailor_documents_screen.dart';
import 'package:dreamjob/features/career_agent/presentation/providers/documents_agent_provider.dart';
import 'package:dreamjob/features/career_agent/presentation/providers/form_agent_provider.dart';
import 'package:dreamjob/features/swipes/presentation/providers/swipes_provider.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';
import 'package:dreamjob/features/vacancies/presentation/screens/job_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'fakes/fake_career_agent_repository.dart';
import 'fakes/fake_swipes_repository.dart';
import 'fakes/fake_vacancies_repository.dart';
import 'helpers/fake_auth_provider.dart';
import 'helpers/providers.dart';

void main() {
  const vacancy = Vacancy(
    id: 'vac-1',
    empresaId: 'emp-1',
    reclutadorId: 'rec-1',
    titulo: 'Desarrollador Flutter',
    descripcion:
        'Construirás aplicaciones móviles con Flutter y Firebase. Integración con Firebase y pruebas automatizadas.',
    ubicacion: 'Bogotá',
    tecnologias: [
      Technology(id: 't-flutter', nombre: 'Flutter', categoria: 'Móvil'),
      Technology(id: 't-dart', nombre: 'Dart', categoria: 'Móvil'),
    ],
    empresa: CompanyProfile(
      id: 'emp-1',
      nombre: 'NovaTech Labs',
      descripcion: 'Software móvil',
      monograma: 'NT',
    ),
  );

  group('#52 ATS scoring', () {
    test('Required technologies come first, then repeated words', () {
      final keywords = extractVacancyKeywords(vacancy, maxKeywords: 5);
      expect(keywords.take(2), ['Flutter', 'Dart']);
      expect(keywords, contains('firebase'));
      expect(keywords.toSet().length, keywords.length);
    });

    test('Scores coverage ignoring accents and case', () {
      final score = scoreDocument(
        document: 'Experiencia en APLICACIÓN móvil con flutter',
        keywords: ['Flutter', 'aplicacion', 'Firebase', 'Dart'],
      );
      expect(score.covered, ['Flutter', 'aplicacion']);
      expect(score.missing, ['Firebase', 'Dart']);
      expect(score.score, 50);
    });

    test('Does not count a keyword hidden inside another word', () {
      final score = scoreDocument(document: 'Godot', keywords: ['Go']);
      expect(score.score, 0);
    });
  });

  group('#53 Saved answers and question parsing', () {
    const bank = [
      FrequentAnswer(
        id: 'f1',
        question: '¿Cuál es tu expectativa salarial?',
        answer: '6.000.000 COP',
      ),
      FrequentAnswer(
        id: 'f2',
        question: '¿Cuál es tu disponibilidad para iniciar?',
        answer: 'Inmediata',
      ),
    ];

    test('Reuses a saved answer for a similar question', () {
      expect(findSavedAnswer('Expectativa salarial', bank)?.id, 'f1');
      expect(findSavedAnswer('¿Disponibilidad para iniciar?', bank)?.id, 'f2');
      expect(findSavedAnswer('¿Por qué quieres trabajar aquí?', bank), isNull);
    });

    test('Splits pasted forms and strips numbering', () {
      expect(
        FormAgentProvider.parseQuestions(
          '1. Nombre\n\n- Salario\n2) Motivación  ',
        ),
        ['Nombre', 'Salario', 'Motivación'],
      );
      expect(FormAgentProvider.validateQuestions(const []), isNotNull);
      expect(
        FormAgentProvider.validateQuestions(List.filled(16, 'Pregunta')),
        contains('15'),
      );
    });
  });

  group('#52 DocumentsAgentProvider', () {
    test('Needs a base resume before tailoring', () async {
      final provider = buildDocumentsAgentProvider(
        repository: FakeCareerAgentRepository(),
      );
      await provider.loadBaseResume('cand-1');
      expect(
        await provider.tailor(userId: 'cand-1', vacancy: vacancy),
        isFalse,
      );
      expect(provider.error, contains('hoja de vida base'));
    });

    test('Tailors, scores before and after, stores and logs', () async {
      final repo = FakeCareerAgentRepository(
        baseResume: 'Desarrollador móvil con experiencia en Dart.',
      );
      final provider = buildDocumentsAgentProvider(repository: repo);
      await provider.loadBaseResume('cand-1');

      expect(await provider.tailor(userId: 'cand-1', vacancy: vacancy), isTrue);

      expect(provider.resultFor('vac-1'), isNotNull);
      expect(provider.resultFor('vac-2'), isNull);
      expect(
        provider.finalScore!.score,
        greaterThan(provider.initialScore!.score),
      );
      expect(repo.savedDocuments.single['vacancyId'], 'vac-1');
      expect(repo.log.single['action'], AtsLogActions.documentsTailored);
    });

    test('Keeps the documents when the history cannot be saved', () async {
      final repo = FakeCareerAgentRepository(baseResume: 'CV base')
        ..failSaves = true;
      final provider = buildDocumentsAgentProvider(repository: repo);
      await provider.loadBaseResume('cand-1');

      expect(await provider.tailor(userId: 'cand-1', vacancy: vacancy), isTrue);
      expect(provider.result, isNotNull);
      expect(provider.warning, isNotNull);
    });

    test('Shows the Spanish message sent by the agent', () async {
      final repo = FakeCareerAgentRepository(baseResume: 'CV base')
        ..tailorError = const CareerAgentException(
          'agent_not_configured',
          'El agente de IA no está configurado en el servidor',
        );
      final provider = buildDocumentsAgentProvider(repository: repo);
      await provider.loadBaseResume('cand-1');

      await provider.tailor(userId: 'cand-1', vacancy: vacancy);
      expect(
        provider.error,
        'El agente de IA no está configurado en el servidor',
      );
    });
  });

  group('#53 FormAgentProvider', () {
    test(
      'Uses saved answers first and only asks the agent for the rest',
      () async {
        final repo = FakeCareerAgentRepository(
          faq: const [
            FrequentAnswer(
              id: 'f1',
              question: '¿Cuál es tu expectativa salarial?',
              answer: '6.000.000 COP',
            ),
          ],
        );
        final provider = buildFormAgentProvider(repository: repo);

        final ok = await provider.draftAnswers(
          userId: 'cand-1',
          vacancyId: 'vac-1',
          rawQuestions: '¿Expectativa salarial?\n¿Por qué NovaTech?',
          formUrl: 'https://empleos.novatech.co/form',
        );

        expect(ok, isTrue);
        expect(provider.drafts.map((d) => d.source), [
          AnswerSources.savedAnswer,
          AnswerSources.agent,
        ]);
        expect(provider.drafts.first.answer, '6.000.000 COP');
        expect(repo.draftedQuestions.single, ['¿Por qué NovaTech?']);
        final filled = repo.log.single;
        expect(filled['action'], AtsLogActions.formFilled);
        expect(filled['detail']['desde_banco'], 1);
        expect(
          filled['detail']['formulario_url'],
          'https://empleos.novatech.co/form',
        );
      },
    );

    test('Blocks the submission until placeholders are completed', () async {
      final repo = FakeCareerAgentRepository()
        ..draftError = Exception('Simulated agent failure');
      final provider = buildFormAgentProvider(repository: repo);

      expect(
        await provider.draftAnswers(
          userId: 'cand-1',
          rawQuestions: '¿Número de documento?',
        ),
        isFalse,
      );
      expect(provider.drafts.single.needsInput, isTrue);

      expect(await provider.markSubmitted(userId: 'cand-1'), isFalse);
      expect(provider.error, contains('Completa'));

      provider.updateDraft(0, '1.144.000.000');
      expect(await provider.markSubmitted(userId: 'cand-1'), isTrue);
      final submitted = repo.log.last;
      expect(submitted['action'], AtsLogActions.formSubmitted);
      expect(
        (submitted['detail']['respuestas'] as List).single['respuesta'],
        '1.144.000.000',
      );
    });
  });

  group('#52 and #53 screens', () {
    late FakeAuthProvider auth;
    late FakeCareerAgentRepository repo;
    late DocumentsAgentProvider documents;
    late FormAgentProvider forms;

    setUp(() {
      auth = FakeAuthProvider()
        ..setCandidate(
          nombre: 'Carlos Demo',
          email: 'carlos.demo@dreamjob.co',
          ciudad: 'Cali',
          candidateId: 'cand-1',
        );
      repo = FakeCareerAgentRepository();
      documents = buildDocumentsAgentProvider(repository: repo);
      forms = buildFormAgentProvider(repository: repo);
    });

    Widget wrap(Widget home) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<DocumentsAgentProvider>.value(
            value: documents,
          ),
          ChangeNotifierProvider<FormAgentProvider>.value(value: forms),
          ChangeNotifierProvider<SwipesProvider>(
            create: (_) => buildSwipesProvider(
              swipesRepository: FakeSwipesRepository(),
              vacanciesRepository: FakeVacanciesRepository(),
            ),
          ),
        ],
        child: MaterialApp(
          home: home,
          routes: {'/profile/ats-log': (_) => const AtsLogScreen()},
          onGenerateRoute: (settings) => MaterialPageRoute(
            builder: (_) => settings.name == '/agent/documents'
                ? TailorDocumentsScreen(vacancy: settings.arguments as Vacancy)
                : FormAutofillScreen(vacancy: settings.arguments as Vacancy?),
          ),
        ),
      );
    }

    testWidgets('Job detail offers the career agent to candidates', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const JobDetailScreen(vacancy: vacancy)));
      await tester.pumpAndSettle();

      final button = find.byKey(const Key('btn_agent_tailor'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.byType(TailorDocumentsScreen), findsOneWidget);
    });

    testWidgets('Saves the base resume, tailors and switches documents', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(const TailorDocumentsScreen(vacancy: vacancy)),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('field_base_resume')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('field_base_resume')),
        'Desarrollador móvil con Dart.',
      );
      await tester.tap(find.byKey(const Key('btn_save_base_resume')));
      await tester.pumpAndSettle();
      expect(repo.baseResume, 'Desarrollador móvil con Dart.');

      await tester.tap(find.byKey(const Key('btn_tailor_documents')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ats_score_card')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('tailored_document_text')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('Perfil: Desarrollador Flutter'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('Carta'),
        -100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Carta'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Estimado equipo de NovaTech'),
        findsOneWidget,
      );
    });

    testWidgets('Fills the base resume from an uploaded file', (tester) async {
      repo.extractedResume = 'Ana Pérez\nDesarrolladora Flutter';
      await tester.pumpWidget(
        wrap(
          TailorDocumentsScreen(
            vacancy: vacancy,
            pickResumeFile: () async => [0x25, 0x50, 0x44, 0x46],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_upload_resume')));
      await tester.pumpAndSettle();

      expect(repo.lastUploadedBytes, [0x25, 0x50, 0x44, 0x46]);
      final field = tester.widget<TextField>(
        find.byKey(const Key('field_base_resume')),
      );
      expect(field.controller!.text, 'Ana Pérez\nDesarrolladora Flutter');
      // Nothing is saved until the candidate reviews the text.
      expect(repo.baseResume, isNull);
    });

    testWidgets('Shows the server message when the file cannot be read', (
      tester,
    ) async {
      repo.extractError = Exception('unreadable');
      await tester.pumpWidget(
        wrap(
          TailorDocumentsScreen(
            vacancy: vacancy,
            pickResumeFile: () async => [1, 2, 3],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_upload_resume')));
      await tester.pumpAndSettle();

      expect(
        find.text('No pudimos leer el archivo, intenta con otro'),
        findsOneWidget,
      );
    });

    testWidgets(
      'Drafts form answers, records the submission and shows the log',
      (tester) async {
        await tester.pumpWidget(
          wrap(const FormAutofillScreen(vacancy: vacancy)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('field_form_questions')),
          '¿Por qué quieres trabajar en NovaTech?',
        );
        await tester.tap(find.byKey(const Key('btn_draft_answers')));
        await tester.pumpAndSettle();

        expect(find.text('Agente IA'), findsOneWidget);
        expect(
          find.text(
            'Respuesta del agente para: ¿Por qué quieres trabajar en NovaTech?',
          ),
          findsOneWidget,
        );

        final submit = find.byKey(const Key('btn_mark_form_submitted'));
        await tester.scrollUntilVisible(
          submit,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('form_submitted_confirmation')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('btn_open_ats_log')));
        await tester.pumpAndSettle();
        expect(find.text('Formulario marcado como enviado'), findsOneWidget);
        expect(
          find.text('Formulario diligenciado por el agente'),
          findsOneWidget,
        );
      },
    );
  });
}
