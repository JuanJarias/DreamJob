import 'package:dreamjob/features/applications/domain/entities/application.dart';
import 'package:dreamjob/features/applications/presentation/providers/applications_provider.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fakes/fake_applications_repository.dart';
import 'helpers/providers.dart';

void main() {
  const techFlutter =
      Technology(id: 't-flutter', nombre: 'Flutter', categoria: 'Móvil');

  const vacante = Vacancy(
    id: 'vac-1',
    empresaId: 'emp-1',
    reclutadorId: 'rec-1',
    titulo: 'Desarrollador Flutter',
    descripcion: 'App móvil con Supabase',
    ubicacion: 'Cali',
    tecnologias: [techFlutter],
    empresa: CompanyProfile(
      id: 'emp-1',
      nombre: 'NovaTech Labs',
      descripcion: 'Ingeniería móvil',
      monograma: 'NT',
    ),
  );

  final candidate = CandidateProfile(
    id: 'cand-1',
    nombre: 'Valentina Rodríguez',
    email: 'valentina@icesi.edu.co',
    ciudad: 'Cali',
    fechaNacimiento: DateTime(2003, 5, 10),
    seniority: JobSeniorities.junior,
    salarioMinimo: 3200000,
    tecnologias: const [techFlutter],
  );

  group('ApplicationsProvider Tests (HU-01 a HU-04)', () {
    late FakeApplicationsRepository repo;
    late ApplicationsProvider provider;

    setUp(() {
      repo = FakeApplicationsRepository();
      provider = buildApplicationsProvider(repository: repo);
    });

    tearDown(() {
      provider.dispose();
    });

    test('Separa postulantes pendientes y evaluados y evita matches duplicados',
        () async {
      final applicant = VacancyApplicantRecord(
        swipeId: 'sw-1',
        vacanteId: 'vac-1',
        vacante: vacante,
        candidate: candidate,
        appliedAt: DateTime(2026, 11, 20),
      );
      repo.seedPostulante(applicant);

      await provider.cargarPostulantesVacante(vacante);
      expect(provider.pendientesParaVacante('vac-1').length, 1);
      expect(provider.evaluadosParaVacante('vac-1'), isEmpty);

      final result = await provider.evaluarPostulante(
        vacante: vacante,
        applicant: applicant,
        aprobado: true,
        reclutadorId: 'rec-1',
      );

      expect(result, isNotNull);
      expect(result!.aprobado, isTrue);
      expect(result.estado, ApplicationStages.matchConfirmado);
      expect(provider.pendientesParaVacante('vac-1'), isEmpty);
      expect(provider.evaluadosParaVacante('vac-1').length, 1);
      expect(provider.matchesActivos.length, 1);

      // Evaluar nuevamente el mismo par candidato-vacante no duplica matches activos
      final updatedApplicant = provider.evaluadosParaVacante('vac-1').first;
      await provider.evaluarPostulante(
        vacante: vacante,
        applicant: updatedApplicant,
        aprobado: true,
        reclutadorId: 'rec-1',
      );
      expect(provider.matchesActivos.length, 1);
    });

    test('Descartar postulante mueve su estado a cerrada sin crear match',
        () async {
      final applicant = VacancyApplicantRecord(
        swipeId: 'sw-2',
        vacanteId: 'vac-1',
        vacante: vacante,
        candidate: candidate,
      );
      repo.seedPostulante(applicant);
      await provider.cargarPostulantesVacante(vacante);

      final result = await provider.evaluarPostulante(
        vacante: vacante,
        applicant: applicant,
        aprobado: false,
        reclutadorId: 'rec-1',
      );

      expect(result, isNotNull);
      expect(result!.aprobado, isFalse);
      expect(result.matchId, isNull);
      expect(result.estado, ApplicationStages.cerrada);
      expect(provider.pendientesParaVacante('vac-1'), isEmpty);
      expect(provider.matchesActivos, isEmpty);
      expect(
        provider.evaluadosParaVacante('vac-1').first.estado,
        ApplicationStages.cerrada,
      );
    });

    test('Valida observación <= 280 caracteres y propaga cambio de etapa y nota',
        () async {
      repo.seedPostulacion(
        CandidateApplicationRecord(
          id: 'post-1',
          usuarioId: 'cand-1',
          vacanteId: 'vac-1',
          matchId: 'match-1',
          matchActivo: true,
          estado: ApplicationStages.matchConfirmado,
          vacante: vacante,
          createdAt: DateTime(2026, 11, 20),
          updatedAt: DateTime(2026, 11, 21),
        ),
      );
      repo.seedPostulante(
        VacancyApplicantRecord(
          swipeId: 'sw-1',
          vacanteId: 'vac-1',
          vacante: vacante,
          candidate: candidate,
          postulacionId: 'post-1',
          matchId: 'match-1',
          matchActivo: true,
          revisadoPor: 'rec-1',
          estado: ApplicationStages.matchConfirmado,
        ),
      );
      repo.seedMatch(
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

      await provider.cargarPostulacionesYMatchesCandidato('cand-1');
      await provider.cargarPostulantesVacante(vacante);

      final tooLong = await provider.actualizarEstado(
        postulacionId: 'post-1',
        estado: ApplicationStages.enEntrevista,
        nota: 'x' * 281,
        vacanteId: 'vac-1',
      );
      expect(tooLong, isFalse);
      expect(provider.error, contains('280'));

      final ok = await provider.actualizarEstado(
        postulacionId: 'post-1',
        estado: ApplicationStages.enEntrevista,
        nota: 'Entrevista técnica confirmada por correo.',
        vacanteId: 'vac-1',
      );
      expect(ok, isTrue);
      expect(repo.actualizarEstadoLlamado, isTrue);
      expect(
        provider.postulacionPorVacante('vac-1')?.estado,
        ApplicationStages.enEntrevista,
      );
      expect(
        provider.postulacionPorVacante('vac-1')?.notaEstado,
        'Entrevista técnica confirmada por correo.',
      );
      expect(
        provider.matchesActivos.first.estadoPostulacion,
        ApplicationStages.enEntrevista,
      );
    });
  });
}
