import 'package:dreamjob/features/applications/domain/entities/application.dart';
import 'package:dreamjob/features/applications/presentation/providers/applications_provider.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/interviews/domain/entities/interview.dart';
import 'package:dreamjob/features/interviews/presentation/screens/schedule_interview_screen.dart';
import 'package:dreamjob/features/interviews/presentation/providers/interviews_provider.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'fakes/fake_applications_repository.dart';
import 'fakes/fake_interviews_repository.dart';
import 'helpers/providers.dart';

void main() {
  const vacante = Vacancy(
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

  // Mediodía del día 15 para permitir elegir fácilmente un día pasado (ej. 10)
  // o un día futuro (ej. 20) dentro del mismo mes en showDatePicker.
  final fixedNow = DateTime(2026, 11, 15, 12, 0);

  group('HU-05: ScheduleInterviewScreen Widget Tests', () {
    late FakeApplicationsRepository fakeAppsRepo;
    late FakeInterviewsRepository fakeInterviewsRepo;
    late ApplicationsProvider appsProvider;
    late InterviewsProvider interviewsProvider;

    setUp(() {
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

    Widget buildApp({InterviewRecord? existing}) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<ApplicationsProvider>.value(
            value: appsProvider,
          ),
          ChangeNotifierProvider<InterviewsProvider>.value(
            value: interviewsProvider,
          ),
        ],
        child: MaterialApp(
          home: ScheduleInterviewScreen(
            args: ScheduleInterviewArguments(
              matchId: 'match-1',
              postulacionId: 'post-1',
              vacanteId: 'vac-1',
              candidateName: 'Valentina Rodríguez',
              candidateEmail: 'valentina@icesi.edu.co',
              vacancyTitle: 'Ingeniero Flutter',
              existingInterview: existing,
            ),
          ),
        ),
      );
    }

    testWidgets(
      'Valida campos obligatorios en español y fecha posterior al momento actual',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        // 1. Enviar formulario vacío
        final submitBtn = find.byKey(const Key('btn_submit_interview'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Selecciona la fecha y hora de la entrevista'),
          findsOneWidget,
        );
        expect(
          find.text('Ingresa el enlace de la reunión virtual'),
          findsOneWidget,
        );
        expect(fakeInterviewsRepo.programarLlamado, isFalse);

        // 2. Cambiar modalidad a Presencial verifica mensaje adaptado
        final presencialChip = find.byKey(const Key('modality_chip_Presencial'));
        await tester.ensureVisible(presencialChip);
        await tester.tap(presencialChip);
        await tester.pumpAndSettle();

        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Ingresa la dirección del encuentro presencial'),
          findsOneWidget,
        );

        // 3. Elegir fecha pasada (día 10 de noviembre de 2026, antes del 15)
        final datePickerTile = find.byKey(const Key('picker_interview_date'));
        await tester.ensureVisible(datePickerTile);
        await tester.tap(datePickerTile);
        await tester.pumpAndSettle();

        await tester.tap(find.text('10'));
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        final timePickerTile = find.byKey(const Key('picker_interview_time'));
        await tester.tap(timePickerTile);
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('field_interview_access')),
          'Calle 5 # 10-20, Oficina 301',
        );

        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'La fecha y hora deben ser posteriores al momento actual',
          ),
          findsOneWidget,
        );
        expect(fakeInterviewsRepo.programarLlamado, isFalse);
      },
    );

    testWidgets(
      'Agenda entrevista válida y actualiza automáticamente postulación a En entrevista',
      (WidgetTester tester) async {
        fakeAppsRepo.seedPostulacion(
          CandidateApplicationRecord(
            id: 'post-1',
            usuarioId: 'cand-1',
            vacanteId: 'vac-1',
            matchId: 'match-1',
            matchActivo: true,
            estado: ApplicationStages.matchConfirmado,
            vacante: vacante,
          ),
        );
        fakeAppsRepo.seedMatch(
          const MatchRecord(
            id: 'match-1',
            usuarioId: 'cand-1',
            vacanteId: 'vac-1',
            reclutadorId: 'rec-1',
            postulacionId: 'post-1',
            estadoPostulacion: ApplicationStages.matchConfirmado,
            vacante: vacante,
          ),
        );
        fakeInterviewsRepo.seedMatchContext(
          const MatchRecord(
            id: 'match-1',
            usuarioId: 'cand-1',
            vacanteId: 'vac-1',
            reclutadorId: 'rec-1',
            postulacionId: 'post-1',
            vacante: vacante,
          ),
        );

        await appsProvider.cargarPostulacionesYMatchesCandidato('cand-1');

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        // Elegir etapa Entrevista técnica
        await tester.tap(
          find.byKey(const Key('stage_chip_Entrevista técnica')),
        );
        await tester.pumpAndSettle();

        // Elegir fecha futura (día 20 de noviembre de 2026)
        await tester.tap(find.byKey(const Key('picker_interview_date')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('20'));
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        // Elegir hora
        await tester.tap(find.byKey(const Key('picker_interview_time')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('field_interview_access')),
          'https://meet.google.com/tech-demo',
        );
        await tester.enterText(
          find.byKey(const Key('field_interview_notes')),
          'Traer ejemplos de código en Flutter.',
        );

        final submitBtn = find.byKey(const Key('btn_submit_interview'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(fakeInterviewsRepo.programarLlamado, isTrue);
        expect(interviewsProvider.proximas.length, 1);
        expect(
          interviewsProvider.proximas.first.etapa,
          InterviewStages.entrevistaTecnica,
        );
        expect(
          interviewsProvider.proximas.first.detalleAcceso,
          'https://meet.google.com/tech-demo',
        );
        expect(
          appsProvider.postulacionPorVacante('vac-1')?.estado,
          ApplicationStages.enEntrevista,
        );
        expect(
          appsProvider.matchesActivos.first.estadoPostulacion,
          ApplicationStages.enEntrevista,
        );
      },
    );
  });
}
