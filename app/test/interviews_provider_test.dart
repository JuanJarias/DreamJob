import 'package:dreamjob/features/applications/domain/entities/application.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/interviews/domain/entities/interview.dart';
import 'package:dreamjob/features/interviews/presentation/providers/interviews_provider.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fakes/fake_applications_repository.dart';
import 'fakes/fake_interviews_repository.dart';
import 'helpers/providers.dart';

void main() {
  const vacante = Vacancy(
    id: 'vac-1',
    empresaId: 'emp-1',
    reclutadorId: 'rec-1',
    titulo: 'Desarrollador Flutter',
    descripcion: 'App móvil',
    ubicacion: 'Cali',
    empresa: CompanyProfile(
      id: 'emp-1',
      nombre: 'NovaTech',
      descripcion: 'Móvil',
      monograma: 'NT',
    ),
  );

  final fixedNow = DateTime(2026, 11, 29, 14, 0);

  group('InterviewsProvider Tests (HU-05 & HU-06)', () {
    late FakeApplicationsRepository fakeAppsRepo;
    late FakeInterviewsRepository fakeRepo;
    late InterviewsProvider provider;

    setUp(() {
      fakeAppsRepo = FakeApplicationsRepository();
      fakeRepo = FakeInterviewsRepository(applicationsRepository: fakeAppsRepo);
      provider = buildInterviewsProvider(
        repository: fakeRepo,
        nowProvider: () => fixedNow,
      );
    });

    tearDown(() {
      provider.dispose();
    });

    test('Valida campos obligatorios y fecha posterior al momento actual',
        () async {
      final past = await provider.programarEntrevista(
        matchId: 'match-1',
        etapa: InterviewStages.llamadaInicial,
        fechaHora: fixedNow.subtract(const Duration(minutes: 5)),
        modalidad: InterviewModalities.virtual,
        detalleAcceso: 'https://meet.google.com/abc',
      );
      expect(past, isNull);
      expect(
        provider.error,
        'La fecha y hora deben ser posteriores al momento actual',
      );
      expect(fakeRepo.programarLlamado, isFalse);

      final missingAccess = await provider.programarEntrevista(
        matchId: 'match-1',
        etapa: InterviewStages.entrevistaTecnica,
        fechaHora: fixedNow.add(const Duration(days: 1)),
        modalidad: InterviewModalities.presencial,
        detalleAcceso: '   ',
      );
      expect(missingAccess, isNull);
      expect(
        provider.error,
        'Ingresa la dirección del encuentro presencial',
      );
      expect(fakeRepo.programarLlamado, isFalse);
    });

    test('Programa, reprograma, marca realizada, guarda nota y cancela con motivo',
        () async {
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
      fakeRepo.seedMatchContext(
        const MatchRecord(
          id: 'match-1',
          usuarioId: 'cand-1',
          vacanteId: 'vac-1',
          reclutadorId: 'rec-1',
          postulacionId: 'post-1',
          vacante: vacante,
        ),
      );

      final created = await provider.programarEntrevista(
        matchId: 'match-1',
        postulacionId: 'post-1',
        etapa: InterviewStages.llamadaInicial,
        fechaHora: fixedNow.add(const Duration(days: 2)),
        modalidad: InterviewModalities.virtual,
        detalleAcceso: 'https://meet.google.com/xyz',
        notasPreparacion: 'Traer preguntas sobre el equipo.',
      );

      expect(created, isNotNull);
      expect(provider.proximas.length, 1);
      expect(provider.historial, isEmpty);
      expect(fakeRepo.programarLlamado, isTrue);
      final postActualizada =
          (await fakeAppsRepo.obtenerPostulacionesCandidato('cand-1')).first;
      expect(postActualizada.estado, ApplicationStages.enEntrevista);

      final rescheduled = await provider.reprogramarEntrevista(
        entrevistaId: created!.id,
        etapa: InterviewStages.entrevistaTecnica,
        fechaHora: fixedNow.add(const Duration(days: 3)),
        modalidad: InterviewModalities.presencial,
        detalleAcceso: 'Oficina 402',
      );
      expect(rescheduled, isNotNull);
      expect(provider.proximas.first.etapa, InterviewStages.entrevistaTecnica);
      expect(provider.proximas.first.detalleAcceso, 'Oficina 402');

      final marked = await provider.marcarComoRealizada(created.id);
      expect(marked, isTrue);
      expect(provider.proximas, isEmpty);
      expect(provider.historial.length, 1);
      expect(provider.historial.first.isRealizada, isTrue);

      final emptyNote = await provider.guardarNotaCandidato(
        entrevistaId: created.id,
        nota: '   ',
      );
      expect(emptyNote, isFalse);
      expect(provider.error, 'Escribe una nota personal antes de guardar');

      final savedNote = await provider.guardarNotaCandidato(
        entrevistaId: created.id,
        nota: 'Me fue bien en Flutter; repasar Streams.',
      );
      expect(savedNote, isTrue);
      expect(
        provider.historial.first.notaCandidato,
        'Me fue bien en Flutter; repasar Streams.',
      );

      // Segunda entrevista para probar cancelación
      final second = await provider.programarEntrevista(
        matchId: 'match-1',
        etapa: InterviewStages.entrevistaFinal,
        fechaHora: fixedNow.add(const Duration(days: 4)),
        modalidad: InterviewModalities.virtual,
        detalleAcceso: 'https://zoom.us/j/123',
      );
      expect(second, isNotNull);

      final cancelNoReason = await provider.cancelarEntrevista(
        entrevistaId: second!.id,
        motivo: '',
      );
      expect(cancelNoReason, isFalse);
      expect(provider.error, 'Debes indicar el motivo de la cancelación');

      final cancelled = await provider.cancelarEntrevista(
        entrevistaId: second.id,
        motivo: 'Cambio de horario por comité técnico',
      );
      expect(cancelled, isTrue);
      expect(provider.proximas, isEmpty);
      expect(provider.historial.length, 2);
      expect(provider.historial.first.isCancelada, isTrue);
      expect(
        provider.historial.first.motivoCancelacion,
        'Cambio de horario por comité técnico',
      );
    });

    test('Ordena próximas por fecha más cercana e historial por más reciente',
        () async {
      fakeRepo.seedEntrevista(
        InterviewRecord(
          id: 'e-far',
          matchId: 'm-1',
          vacanteId: 'vac-1',
          usuarioId: 'cand-1',
          reclutadorId: 'rec-1',
          etapa: InterviewStages.entrevistaFinal,
          fechaHora: fixedNow.add(const Duration(days: 5)),
          modalidad: InterviewModalities.virtual,
          detalleAcceso: 'https://meet/far',
          estado: InterviewStatuses.programada,
        ),
      );
      fakeRepo.seedEntrevista(
        InterviewRecord(
          id: 'e-near',
          matchId: 'm-1',
          vacanteId: 'vac-1',
          usuarioId: 'cand-1',
          reclutadorId: 'rec-1',
          etapa: InterviewStages.llamadaInicial,
          fechaHora: fixedNow.add(const Duration(hours: 3)),
          modalidad: InterviewModalities.virtual,
          detalleAcceso: 'https://meet/near',
          estado: InterviewStatuses.programada,
        ),
      );
      fakeRepo.seedEntrevista(
        InterviewRecord(
          id: 'e-past-old',
          matchId: 'm-1',
          vacanteId: 'vac-1',
          usuarioId: 'cand-1',
          reclutadorId: 'rec-1',
          etapa: InterviewStages.llamadaInicial,
          fechaHora: fixedNow.subtract(const Duration(days: 5)),
          modalidad: InterviewModalities.virtual,
          detalleAcceso: 'https://meet/old',
          estado: InterviewStatuses.realizada,
        ),
      );
      fakeRepo.seedEntrevista(
        InterviewRecord(
          id: 'e-past-new',
          matchId: 'm-1',
          vacanteId: 'vac-1',
          usuarioId: 'cand-1',
          reclutadorId: 'rec-1',
          etapa: InterviewStages.entrevistaTecnica,
          fechaHora: fixedNow.subtract(const Duration(days: 1)),
          modalidad: InterviewModalities.presencial,
          detalleAcceso: 'Calle 5',
          estado: InterviewStatuses.cancelada,
          motivoCancelacion: 'Reagendada',
        ),
      );

      await provider.cargarEntrevistas(
        userId: 'cand-1',
        role: UserRole.candidato,
      );

      expect(provider.proximas.map((e) => e.id).toList(), ['e-near', 'e-far']);
      expect(
        provider.historial.map((e) => e.id).toList(),
        ['e-past-new', 'e-past-old'],
      );
    });
  });
}
