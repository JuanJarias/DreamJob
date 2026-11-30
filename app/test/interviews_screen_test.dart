import 'package:dreamjob/features/applications/presentation/providers/applications_provider.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/interviews/domain/entities/interview.dart';
import 'package:dreamjob/features/interviews/presentation/screens/interviews_screen.dart';
import 'package:dreamjob/features/interviews/presentation/providers/interviews_provider.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'fakes/fake_applications_repository.dart';
import 'fakes/fake_interviews_repository.dart';
import 'helpers/fake_auth_provider.dart';
import 'helpers/providers.dart';

void main() {
  const vacA = Vacancy(
    id: 'vac-1',
    empresaId: 'emp-1',
    reclutadorId: 'rec-1',
    titulo: 'Ingeniero Flutter',
    descripcion: 'App móvil',
    ubicacion: 'Cali',
    empresa: CompanyProfile(
      id: 'emp-1',
      nombre: 'NovaTech Labs',
      descripcion: 'Móvil',
      monograma: 'NT',
    ),
  );

  final cand = CandidateProfile(
    id: 'cand-1',
    nombre: 'Valentina Rodríguez',
    email: 'valentina@icesi.edu.co',
    ciudad: 'Cali',
    fechaNacimiento: DateTime(2003, 5, 1),
  );

  final fixedNow = DateTime(2026, 11, 15, 12, 0);

  group('HU-05 & HU-06: InterviewsScreen Widget Tests', () {
    late FakeAuthProvider fakeAuth;
    late FakeApplicationsRepository fakeAppsRepo;
    late FakeInterviewsRepository fakeInterviewsRepo;
    late ApplicationsProvider appsProvider;
    late InterviewsProvider interviewsProvider;

    setUp(() {
      fakeAuth = FakeAuthProvider();
      fakeAppsRepo = FakeApplicationsRepository();
      fakeInterviewsRepo = FakeInterviewsRepository(
        applicationsRepository: fakeAppsRepo,
      );
      appsProvider = buildApplicationsProvider(repository: fakeAppsRepo);
      interviewsProvider = buildInterviewsProvider(
        repository: fakeInterviewsRepo,
        nowProvider: () => fixedNow,
      );
    });

    Widget buildApp() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: fakeAuth),
          ChangeNotifierProvider<ApplicationsProvider>.value(
            value: appsProvider,
          ),
          ChangeNotifierProvider<InterviewsProvider>.value(
            value: interviewsProvider,
          ),
        ],
        child: MaterialApp(
          home: const InterviewsScreen(),
          routes: {
            '/matches': (_) => const Scaffold(body: Text('Pantalla Matches')),
          },
        ),
      );
    }

    testWidgets(
      'Muestra estado vacío en español explicando cómo se habilitan a partir de un match',
      (WidgetTester tester) async {
        fakeAuth.setCandidate(
          candidateId: 'cand-1',
          nombre: 'Valentina Rodríguez',
          email: 'valentina@icesi.edu.co',
          ciudad: 'Cali',
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('empty_interviews_view')), findsOneWidget);
        expect(find.text('Aún no tienes entrevistas agendadas'), findsOneWidget);
        expect(
          find.textContaining('a partir de un match activo'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('btn_empty_interviews_matches')));
        await tester.pumpAndSettle();
        expect(find.text('Pantalla Matches'), findsOneWidget);
      },
    );

    testWidgets(
      'Candidato ve grupos Próximas y Realizadas/Canceladas y guarda nota personal de balance',
      (WidgetTester tester) async {
        fakeAuth.setCandidate(
          candidateId: 'cand-1',
          nombre: 'Valentina Rodríguez',
          email: 'valentina@icesi.edu.co',
          ciudad: 'Cali',
        );

        fakeInterviewsRepo.seedEntrevista(
          InterviewRecord(
            id: 'ent-far',
            matchId: 'm-1',
            vacanteId: 'vac-1',
            usuarioId: 'cand-1',
            reclutadorId: 'rec-1',
            etapa: InterviewStages.entrevistaFinal,
            fechaHora: DateTime(2026, 11, 28, 15, 0),
            modalidad: InterviewModalities.presencial,
            detalleAcceso: 'Calle 5 # 10-20',
            estado: InterviewStatuses.programada,
            vacante: vacA,
            candidate: cand,
          ),
        );
        fakeInterviewsRepo.seedEntrevista(
          InterviewRecord(
            id: 'ent-near',
            matchId: 'm-1',
            vacanteId: 'vac-1',
            usuarioId: 'cand-1',
            reclutadorId: 'rec-1',
            etapa: InterviewStages.llamadaInicial,
            fechaHora: DateTime(2026, 11, 18, 9, 30),
            modalidad: InterviewModalities.virtual,
            detalleAcceso: 'https://meet.google.com/near',
            estado: InterviewStatuses.programada,
            vacante: vacA,
            candidate: cand,
          ),
        );
        fakeInterviewsRepo.seedEntrevista(
          InterviewRecord(
            id: 'ent-done',
            matchId: 'm-1',
            vacanteId: 'vac-1',
            usuarioId: 'cand-1',
            reclutadorId: 'rec-1',
            etapa: InterviewStages.entrevistaTecnica,
            fechaHora: DateTime(2026, 11, 12, 11, 0),
            modalidad: InterviewModalities.virtual,
            detalleAcceso: 'https://meet.google.com/done',
            estado: InterviewStatuses.realizada,
            vacante: vacA,
            candidate: cand,
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('Próximas (2)'), findsOneWidget);
        expect(find.text('NovaTech Labs'), findsWidgets);
        expect(find.text('Programada'), findsNWidgets(2));
        expect(find.text('https://meet.google.com/near'), findsOneWidget);

        // Verifica orden ascendente en próximas (18/11 antes que 28/11)
        final posNear = tester.getTopLeft(find.text('18/11/2026 · 09:30'));
        final posFar = tester.getTopLeft(find.text('28/11/2026 · 15:00'));
        expect(posNear.dy, lessThan(posFar.dy));

        await tester.scrollUntilVisible(
          find.text('Realizadas o canceladas (1)'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.text('Realizadas o canceladas (1)'), findsOneWidget);
        expect(find.text('Realizada'), findsOneWidget);

        // Registrar balance personal en la entrevista realizada
        final noteBtn = find.byKey(const Key('btn_candidate_note_ent-done'));
        await tester.scrollUntilVisible(
          noteBtn,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(noteBtn);
        await tester.pumpAndSettle();

        // Validar nota vacía
        await tester.tap(find.byKey(const Key('btn_save_candidate_note')));
        await tester.pumpAndSettle();
        expect(
          find.text('Escribe una nota personal antes de guardar'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('field_candidate_note')),
          'Buen desempeño en manejo de estado; reforzar pruebas unitarias.',
        );
        await tester.tap(find.byKey(const Key('btn_save_candidate_note')));
        await tester.pumpAndSettle();

        expect(fakeInterviewsRepo.guardarNotaLlamado, isTrue);
        expect(find.text('Mi balance personal'), findsOneWidget);
        expect(
          find.text(
            'Buen desempeño en manejo de estado; reforzar pruebas unitarias.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Reclutador puede marcar como Realizada y cancelar indicando motivo obligatorio',
      (WidgetTester tester) async {
        fakeAuth.setRecruiter(
          recruiterId: 'rec-1',
          nombre: 'Andrés',
          email: 'andres@novatech.co',
          empresaId: 'emp-1',
          empresaNombre: 'NovaTech Labs',
          empresaDescripcion: 'Móvil',
          empresaMonograma: 'NT',
        );

        fakeInterviewsRepo.seedEntrevista(
          InterviewRecord(
            id: 'ent-r1',
            matchId: 'm-1',
            vacanteId: 'vac-1',
            usuarioId: 'cand-1',
            reclutadorId: 'rec-1',
            etapa: InterviewStages.llamadaInicial,
            fechaHora: DateTime(2026, 11, 20, 10, 0),
            modalidad: InterviewModalities.virtual,
            detalleAcceso: 'https://meet.google.com/r1',
            estado: InterviewStatuses.programada,
            vacante: vacA,
            candidate: cand,
          ),
        );
        fakeInterviewsRepo.seedEntrevista(
          InterviewRecord(
            id: 'ent-r2',
            matchId: 'm-1',
            vacanteId: 'vac-1',
            usuarioId: 'cand-1',
            reclutadorId: 'rec-1',
            etapa: InterviewStages.entrevistaTecnica,
            fechaHora: DateTime(2026, 11, 22, 16, 0),
            modalidad: InterviewModalities.presencial,
            detalleAcceso: 'Oficina Central',
            estado: InterviewStatuses.programada,
            vacante: vacA,
            candidate: cand,
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('Valentina Rodríguez'), findsNWidgets(2));
        expect(find.text('Próximas (2)'), findsOneWidget);

        // Marcar ent-r1 como realizada
        await tester.tap(find.byKey(const Key('btn_mark_done_ent-r1')));
        await tester.pumpAndSettle();

        expect(fakeInterviewsRepo.marcarRealizadaLlamado, isTrue);
        expect(find.text('Próximas (1)'), findsOneWidget);
        expect(find.text('Realizadas o canceladas (1)'), findsOneWidget);

        // Cancelar ent-r2 validando motivo obligatorio
        await tester.tap(find.byKey(const Key('btn_cancel_interview_ent-r2')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_confirm_cancel_interview')));
        await tester.pumpAndSettle();
        expect(
          find.text('Debes indicar el motivo de la cancelación'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('field_cancel_reason')),
          'Se reprogramará la siguiente semana.',
        );
        await tester.tap(find.byKey(const Key('btn_confirm_cancel_interview')));
        await tester.pumpAndSettle();

        expect(fakeInterviewsRepo.cancelarLlamado, isTrue);
        expect(find.text('Próximas (0)'), findsOneWidget);
        expect(find.text('Realizadas o canceladas (2)'), findsOneWidget);
        expect(
          find.text('Motivo de cancelación: Se reprogramará la siguiente semana.'),
          findsOneWidget,
        );
      },
    );
  });
}
