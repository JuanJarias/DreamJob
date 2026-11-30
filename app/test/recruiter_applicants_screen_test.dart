import 'package:dreamjob/features/applications/domain/entities/application.dart';
import 'package:dreamjob/features/applications/presentation/screens/recruiter_applicants_screen.dart';
import 'package:dreamjob/features/applications/presentation/providers/applications_provider.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'fakes/fake_applications_repository.dart';
import 'helpers/fake_auth_provider.dart';
import 'helpers/providers.dart';

void main() {
  const techFlutter =
      Technology(id: 't-flutter', nombre: 'Flutter', categoria: 'Móvil');
  const techPython =
      Technology(id: 't-python', nombre: 'Python', categoria: 'Backend');

  const vacante = Vacancy(
    id: 'vac-s3-1',
    empresaId: 'emp-1',
    reclutadorId: 'rec-1',
    titulo: 'Desarrollador Flutter Jr',
    descripcion: 'Construir módulos móviles',
    ubicacion: 'Cali',
    modalidad: JobModalities.remoto,
    seniority: JobSeniorities.junior,
    tecnologias: [techFlutter],
    empresa: CompanyProfile(
      id: 'emp-1',
      nombre: 'NovaTech Labs',
      descripcion: 'Tecnología móvil',
      monograma: 'NT',
    ),
  );

  final candA = CandidateProfile(
    id: 'cand-a',
    nombre: 'Valentina Rodríguez',
    email: 'valentina@icesi.edu.co',
    ciudad: 'Cali',
    fechaNacimiento: DateTime(2003, 4, 15),
    seniority: JobSeniorities.junior,
    salarioMinimo: 3000000,
    resumenPerfil: 'Apasionada por Flutter y pruebas de interfaz.',
    tecnologias: const [techFlutter, techPython],
  );

  final candB = CandidateProfile(
    id: 'cand-b',
    nombre: 'Mateo Silva',
    email: 'mateo@correo.co',
    ciudad: 'Bogotá',
    fechaNacimiento: DateTime(2000, 8, 20),
    seniority: JobSeniorities.semiSenior,
    salarioMinimo: 4500000,
    resumenPerfil: 'Backend Python.',
    tecnologias: const [techPython],
  );

  group('HU-01, HU-02 & HU-04: RecruiterApplicantsScreen Widget Tests', () {
    late FakeAuthProvider fakeAuth;
    late FakeApplicationsRepository fakeRepo;
    late ApplicationsProvider appsProvider;

    setUp(() {
      fakeAuth = FakeAuthProvider()
        ..setRecruiter(
          recruiterId: 'rec-1',
          nombre: 'Andrés Martínez',
          email: 'andres@novatech.co',
          empresaId: 'emp-1',
          empresaNombre: 'NovaTech Labs',
          empresaDescripcion: 'Tecnología móvil',
          empresaMonograma: 'NT',
        );
      fakeRepo = FakeApplicationsRepository();
      appsProvider = buildApplicationsProvider(repository: fakeRepo);
    });

    Widget buildApp() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: fakeAuth),
          ChangeNotifierProvider<ApplicationsProvider>.value(
            value: appsProvider,
          ),
        ],
        child: const MaterialApp(
          home: RecruiterApplicantsScreen(vacancy: vacante),
        ),
      );
    }

    testWidgets(
      'Muestra ficha de candidato, aprueba generando match con diálogo y vacía pendientes',
      (WidgetTester tester) async {
        fakeRepo.seedPostulante(
          VacancyApplicantRecord(
            swipeId: 'sw-a',
            vacanteId: 'vac-s3-1',
            vacante: vacante,
            candidate: candA,
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('Valentina Rodríguez'), findsOneWidget);
        expect(find.textContaining('Cali · '), findsOneWidget);
        expect(find.text('Practicante / Junior'), findsOneWidget);
        expect(find.text('Desde \$ 3.000.000 COP'), findsOneWidget);
        expect(
          find.text('Apasionada por Flutter y pruebas de interfaz.'),
          findsOneWidget,
        );
        expect(find.text('Flutter'), findsOneWidget);
        expect(find.text('Python'), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_approve_applicant_cand-a')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('match_celebration_title')), findsOneWidget);
        expect(find.text('¡Es un Match!'), findsOneWidget);
        expect(
          find.byKey(const Key('btn_match_schedule_interview')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('btn_match_continue_reviewing')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('btn_match_continue_reviewing')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('empty_pending_applicants')),
          findsOneWidget,
        );
        expect(
          find.text('No hay perfiles pendientes por revisar'),
          findsOneWidget,
        );
        expect(appsProvider.matchesActivos.length, 1);
      },
    );

    testWidgets(
      'Descartar candidato lo retira de pendientes y permite actualizar etapa/nota en Evaluados',
      (WidgetTester tester) async {
        fakeRepo.seedPostulante(
          VacancyApplicantRecord(
            swipeId: 'sw-b',
            vacanteId: 'vac-s3-1',
            vacante: vacante,
            candidate: candB,
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_reject_applicant_cand-b')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('empty_pending_applicants')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('tab_applicants_evaluated')));
        await tester.pumpAndSettle();

        expect(find.text('Mateo Silva'), findsOneWidget);
        expect(find.text('Proceso cerrado'), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_update_stage_cand-b')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('stage_choice_en_entrevista')));
        await tester.enterText(
          find.byKey(const Key('field_stage_note')),
          'Te citamos a entrevista técnica el martes.',
        );
        await tester.tap(find.byKey(const Key('btn_save_stage_change')));
        await tester.pumpAndSettle();

        expect(fakeRepo.actualizarEstadoLlamado, isTrue);
        expect(find.text('En entrevista'), findsOneWidget);
        expect(
          find.text('Observación: Te citamos a entrevista técnica el martes.'),
          findsOneWidget,
        );
      },
    );
  });
}
