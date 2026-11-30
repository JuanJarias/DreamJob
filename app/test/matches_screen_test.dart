import 'package:dreamjob/features/applications/domain/entities/application.dart';
import 'package:dreamjob/features/applications/presentation/screens/matches_screen.dart';
import 'package:dreamjob/features/applications/presentation/providers/applications_provider.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/interviews/presentation/providers/interviews_provider.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';
import 'package:dreamjob/features/vacancies/presentation/screens/job_detail_screen.dart';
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
    descripcion: 'Desarrollo de app en Flutter',
    ubicacion: 'Cali',
    modalidad: JobModalities.remoto,
    empresa: CompanyProfile(
      id: 'emp-1',
      nombre: 'NovaTech Labs',
      descripcion: 'Software móvil',
      monograma: 'NT',
    ),
  );

  const vacB = Vacancy(
    id: 'vac-2',
    empresaId: 'emp-2',
    reclutadorId: 'rec-2',
    titulo: 'Backend Python',
    descripcion: 'APIs REST',
    ubicacion: 'Medellín',
    modalidad: JobModalities.hibrido,
    empresa: CompanyProfile(
      id: 'emp-2',
      nombre: 'Andes Cloud',
      descripcion: 'Servicios cloud',
      monograma: 'AC',
    ),
  );

  group('HU-02 & HU-04: MatchesScreen Widget Tests', () {
    late FakeAuthProvider fakeAuth;
    late FakeApplicationsRepository fakeRepo;
    late FakeInterviewsRepository fakeInterviewsRepo;
    late ApplicationsProvider appsProvider;
    late InterviewsProvider interviewsProvider;

    setUp(() {
      fakeAuth = FakeAuthProvider();
      fakeRepo = FakeApplicationsRepository();
      fakeInterviewsRepo = FakeInterviewsRepository(
        applicationsRepository: fakeRepo,
      );
      appsProvider = buildApplicationsProvider(repository: fakeRepo);
      interviewsProvider = buildInterviewsProvider(
        repository: fakeInterviewsRepo,
        nowProvider: () => DateTime(2026, 11, 15, 12, 0),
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
          home: const MatchesScreen(),
          onGenerateRoute: (settings) {
            if (settings.name == '/vacancies/detail') {
              final args = settings.arguments as JobDetailArguments;
              return MaterialPageRoute(
                builder: (_) => JobDetailScreen(
                  vacancy: args.vacancy,
                  showActions: args.showActions,
                  application: args.application,
                ),
              );
            }
            return null;
          },
        ),
      );
    }

    testWidgets(
      'Candidato ve matches activos ordenados de reciente a antiguo con correo del reclutador',
      (WidgetTester tester) async {
        fakeAuth.setCandidate(
          candidateId: 'cand-1',
          nombre: 'Carlos Demo',
          email: 'carlos@dreamjob.app',
          ciudad: 'Cali',
        );

        fakeRepo.seedMatch(
          MatchRecord(
            id: 'match-old',
            usuarioId: 'cand-1',
            vacanteId: 'vac-1',
            reclutadorId: 'rec-1',
            createdAt: DateTime(2026, 11, 20),
            postulacionId: 'post-1',
            estadoPostulacion: ApplicationStages.matchConfirmado,
            vacante: vacA,
            recruiterName: 'Laura Gómez',
            recruiterEmail: 'laura@novatech.co',
          ),
        );
        fakeRepo.seedMatch(
          MatchRecord(
            id: 'match-new',
            usuarioId: 'cand-1',
            vacanteId: 'vac-2',
            reclutadorId: 'rec-2',
            createdAt: DateTime(2026, 11, 28),
            postulacionId: 'post-2',
            estadoPostulacion: ApplicationStages.enEntrevista,
            vacante: vacB,
            recruiterName: 'Andrés',
            recruiterEmail: 'andres@andescloud.co',
          ),
        );
        // Match de otro usuario (no debe mostrarse)
        fakeRepo.seedMatch(
          MatchRecord(
            id: 'match-other',
            usuarioId: 'cand-otro',
            vacanteId: 'vac-2',
            reclutadorId: 'rec-2',
            createdAt: DateTime(2026, 11, 28),
            vacante: vacB,
            recruiterEmail: 'otro@andescloud.co',
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('Mis matches'), findsOneWidget);
        expect(find.text('Backend Python'), findsOneWidget);
        expect(find.text('Ingeniero Flutter'), findsOneWidget);
        expect(find.text('andres@andescloud.co'), findsOneWidget);
        expect(find.text('laura@novatech.co'), findsOneWidget);
        expect(find.text('otro@andescloud.co'), findsNothing);
        expect(find.text('Match el 28/11/2026'), findsOneWidget);
        expect(find.text('Match el 20/11/2026'), findsOneWidget);

        final posNew = tester.getTopLeft(find.text('Backend Python'));
        final posOld = tester.getTopLeft(find.text('Ingeniero Flutter'));
        expect(posNew.dy, lessThan(posOld.dy));
      },
    );

    testWidgets(
      'Reclutador ve correo del candidato en match y puede cambiar etapa',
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

        fakeRepo.seedMatch(
          MatchRecord(
            id: 'match-rec-1',
            usuarioId: 'cand-1',
            vacanteId: 'vac-1',
            reclutadorId: 'rec-1',
            createdAt: DateTime(2026, 11, 28),
            postulacionId: 'post-rec-1',
            estadoPostulacion: ApplicationStages.matchConfirmado,
            vacante: vacA,
            candidate: CandidateProfile(
              id: 'cand-1',
              nombre: 'Valentina Rodríguez',
              email: 'valentina@icesi.edu.co',
              ciudad: 'Cali',
              fechaNacimiento: DateTime(2003, 5, 1),
            ),
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('Valentina Rodríguez'), findsOneWidget);
        expect(find.text('valentina@icesi.edu.co'), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_match_stage_match-rec-1')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('stage_choice_en_entrevista')));
        await tester.enterText(
          find.byKey(const Key('field_stage_note')),
          'Nos vemos en la sesión técnica.',
        );
        await tester.tap(find.byKey(const Key('btn_save_stage_change')));
        await tester.pumpAndSettle();

        expect(find.text('En entrevista'), findsOneWidget);
        expect(
          find.text('Nos vemos en la sesión técnica.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Reclutador agenda entrevista desde match activo y etapa cambia a En entrevista',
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

        final match = MatchRecord(
          id: 'match-rec-2',
          usuarioId: 'cand-1',
          vacanteId: 'vac-1',
          reclutadorId: 'rec-1',
          createdAt: DateTime(2026, 11, 14),
          postulacionId: 'post-rec-2',
          estadoPostulacion: ApplicationStages.matchConfirmado,
          vacante: vacA,
          candidate: CandidateProfile(
            id: 'cand-1',
            nombre: 'Valentina Rodríguez',
            email: 'valentina@icesi.edu.co',
            ciudad: 'Cali',
            fechaNacimiento: DateTime(2003, 5, 1),
          ),
        );
        fakeRepo.seedMatch(match);
        fakeInterviewsRepo.seedMatchContext(match);

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('Match confirmado'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('btn_match_schedule_match-rec-2')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Agendar entrevista'), findsWidgets);

        await tester.tap(find.byKey(const Key('picker_interview_date')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('20'));
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('picker_interview_time')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('field_interview_access')),
          'https://meet.google.com/match-entrevista',
        );

        final submitBtn = find.byKey(const Key('btn_submit_interview'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(fakeInterviewsRepo.programarLlamado, isTrue);
        expect(find.text('En entrevista'), findsOneWidget);
      },
    );
  });
}
