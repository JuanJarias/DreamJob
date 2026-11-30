import 'package:dreamjob/features/applications/domain/entities/application.dart';
import 'package:dreamjob/features/applications/presentation/providers/applications_provider.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/swipes/presentation/providers/swipes_provider.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';
import 'package:dreamjob/features/vacancies/presentation/screens/candidate_liked_jobs_screen.dart';
import 'package:dreamjob/features/vacancies/presentation/screens/job_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'fakes/fake_applications_repository.dart';
import 'fakes/fake_swipes_repository.dart';
import 'fakes/fake_vacancies_repository.dart';
import 'helpers/fake_auth_provider.dart';
import 'helpers/providers.dart';

void main() {
  const empA = CompanyProfile(
    id: 'emp-1',
    nombre: 'NovaTech Labs',
    descripcion: 'Software móvil',
    monograma: 'NT',
  );
  const empB = CompanyProfile(
    id: 'emp-2',
    nombre: 'Andes Cloud',
    descripcion: 'Nube',
    monograma: 'AC',
  );

  const vacRev = Vacancy(
    id: 'vac-rev',
    empresaId: 'emp-1',
    reclutadorId: 'rec-1',
    titulo: 'Mobile Junior',
    descripcion: 'Soporte Flutter',
    ubicacion: 'Cali',
    modalidad: JobModalities.remoto,
    empresa: empA,
  );
  const vacMatch = Vacancy(
    id: 'vac-match',
    empresaId: 'emp-2',
    reclutadorId: 'rec-2',
    titulo: 'Flutter Semi-Senior',
    descripcion: 'Arquitectura Flutter',
    ubicacion: 'Bogotá',
    modalidad: JobModalities.hibrido,
    empresa: empB,
  );
  const vacClosed = Vacancy(
    id: 'vac-closed',
    empresaId: 'emp-1',
    reclutadorId: 'rec-1',
    titulo: 'QA Automatización',
    descripcion: 'Pruebas móviles',
    ubicacion: 'Medellín',
    modalidad: JobModalities.presencial,
    empresa: empA,
  );

  group('HU-03: Seguimiento de postulaciones por estado y cronología', () {
    late FakeAuthProvider fakeAuth;
    late FakeApplicationsRepository fakeAppsRepo;
    late FakeSwipesRepository fakeSwipesRepo;
    late ApplicationsProvider appsProvider;
    late SwipesProvider swipesProvider;

    setUp(() {
      fakeAuth = FakeAuthProvider()
        ..setCandidate(
          candidateId: 'cand-1',
          nombre: 'Carlos Demo',
          email: 'carlos@dreamjob.app',
          ciudad: 'Cali',
        );
      fakeAppsRepo = FakeApplicationsRepository();
      fakeSwipesRepo = FakeSwipesRepository();
      appsProvider = buildApplicationsProvider(repository: fakeAppsRepo);
      swipesProvider = buildSwipesProvider(
        swipesRepository: fakeSwipesRepo,
        vacanciesRepository: FakeVacanciesRepository(
          vacantesIniciales: [vacRev, vacMatch, vacClosed],
        ),
      );

      fakeAppsRepo.seedPostulacion(
        CandidateApplicationRecord(
          id: 'p-1',
          usuarioId: 'cand-1',
          vacanteId: 'vac-rev',
          estado: ApplicationStages.enRevision,
          createdAt: DateTime(2026, 11, 20),
          updatedAt: DateTime(2026, 11, 20),
          vacante: vacRev,
        ),
      );
      fakeAppsRepo.seedPostulacion(
        CandidateApplicationRecord(
          id: 'p-2',
          usuarioId: 'cand-1',
          vacanteId: 'vac-match',
          matchId: 'm-2',
          matchActivo: true,
          estado: ApplicationStages.enEntrevista,
          notaEstado: 'Revisa el reto técnico enviado a tu correo.',
          createdAt: DateTime(2026, 11, 18),
          updatedAt: DateTime(2026, 11, 27),
          matchConfirmadoEn: DateTime(2026, 11, 22),
          enEntrevistaEn: DateTime(2026, 11, 27),
          vacante: vacMatch,
          recruiterEmail: 'reclutador@andescloud.co',
        ),
      );
      fakeAppsRepo.seedPostulacion(
        CandidateApplicationRecord(
          id: 'p-3',
          usuarioId: 'cand-1',
          vacanteId: 'vac-closed',
          estado: ApplicationStages.cerrada,
          notaEstado: 'Vacante cubierta por este ciclo.',
          createdAt: DateTime(2026, 11, 15),
          updatedAt: DateTime(2026, 11, 25),
          cerradaEn: DateTime(2026, 11, 25),
          vacante: vacClosed,
        ),
      );
    });

    Widget buildApp() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: fakeAuth),
          ChangeNotifierProvider<SwipesProvider>.value(value: swipesProvider),
          ChangeNotifierProvider<ApplicationsProvider>.value(
            value: appsProvider,
          ),
        ],
        child: MaterialApp(
          home: const CandidateLikedJobsScreen(),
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
      'Muestra etiquetas por estado, nota del reclutador, filtros y cronología en detalle',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('En revisión'), findsOneWidget);
        expect(find.text('En entrevista'), findsOneWidget);
        expect(find.text('Proceso cerrado'), findsOneWidget);
        expect(
          find.text('Revisa el reto técnico enviado a tu correo.'),
          findsOneWidget,
        );
        expect(find.text('Actualizado el 27/11/2026'), findsOneWidget);

        // Filtrar por En entrevista
        final filterEntrevista = find.byKey(
          const Key('filter_stage_en_entrevista'),
        );
        await tester.ensureVisible(filterEntrevista);
        await tester.tap(filterEntrevista);
        await tester.pumpAndSettle();

        expect(find.text('Flutter Semi-Senior'), findsOneWidget);
        expect(find.text('Mobile Junior'), findsNothing);
        expect(find.text('QA Automatización'), findsNothing);

        // Abrir detalle y verificar resumen cronológico
        await tester.tap(find.byKey(const Key('liked_job_card_vac-match')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('application_timeline_card')),
          findsOneWidget,
        );
        expect(find.text('Seguimiento de postulación'), findsOneWidget);
        expect(
          find.text('Postulación enviada · En revisión'),
          findsOneWidget,
        );
        expect(find.text('Match confirmado'), findsWidgets);
        expect(
          find.text('Nota del reclutador: Revisa el reto técnico enviado a tu correo.'),
          findsOneWidget,
        );
        expect(
          find.text('Contacto de la empresa: reclutador@andescloud.co'),
          findsOneWidget,
        );
      },
    );
  });
}
