import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/deck_filters/domain/entities/deck_filters.dart';
import 'package:dreamjob/features/deck_filters/presentation/screens/deck_filters_screen.dart';
import 'package:dreamjob/features/deck_filters/presentation/providers/deck_filters_provider.dart';
import 'package:dreamjob/features/swipes/presentation/providers/swipes_provider.dart';
import 'package:dreamjob/features/vacancies/domain/entities/vacancy.dart';
import 'package:dreamjob/features/vacancies/presentation/screens/job_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'fakes/fake_deck_filters_repository.dart';
import 'fakes/fake_swipes_repository.dart';
import 'fakes/fake_vacancies_repository.dart';
import 'helpers/fake_auth_provider.dart';
import 'helpers/providers.dart';

void main() {
  const novaTech = CompanyProfile(
    id: 'emp-nova',
    nombre: 'NovaTech Labs',
    descripcion: 'Software móvil',
    monograma: 'NT',
  );
  const andes = CompanyProfile(
    id: 'emp-andes',
    nombre: 'Andes Digital',
    descripcion: 'Consultora',
    monograma: 'AD',
  );

  const fullRange = Vacancy(
    id: 'vac-full',
    empresaId: 'emp-nova',
    reclutadorId: 'rec-1',
    titulo: 'Flutter Semi-Senior',
    descripcion: 'Apps en producción',
    ubicacion: 'Cali',
    salarioMin: 5000000,
    salarioMax: 7000000,
    empresa: novaTech,
  );
  const lowRange = Vacancy(
    id: 'vac-low',
    empresaId: 'emp-andes',
    reclutadorId: 'rec-2',
    titulo: 'QA Junior',
    descripcion: 'Pruebas manuales',
    ubicacion: 'Bogotá',
    salarioMin: 2000000,
    salarioMax: 3000000,
    empresa: andes,
  );
  const noSalary = Vacancy(
    id: 'vac-none',
    empresaId: 'emp-andes',
    reclutadorId: 'rec-2',
    titulo: 'Backend Go',
    descripcion: 'Servicios internos',
    ubicacion: 'Medellín',
    empresa: andes,
  );
  const onlyMinimum = Vacancy(
    id: 'vac-min',
    empresaId: 'emp-andes',
    reclutadorId: 'rec-2',
    titulo: 'Data Analyst',
    descripcion: 'Tableros',
    ubicacion: 'Medellín',
    salarioMin: 6000000,
    empresa: andes,
  );

  group('#55 DeckFilters rules', () {
    test('Without filters every vacancy stays in the deck', () {
      expect(DeckFilters.none.apply([fullRange, lowRange, noSalary]), [
        fullRange,
        lowRange,
        noSalary,
      ]);
    });

    test('Blocked companies are removed from the deck', () {
      const filters = DeckFilters(blockedCompanyIds: {'emp-andes'});
      expect(filters.apply([fullRange, lowRange, noSalary]), [fullRange]);
    });

    test('Strict salary keeps only verified ranges that reach the minimum', () {
      const filters = DeckFilters(strictSalary: true, minimumSalary: 4000000);
      expect(filters.apply([fullRange, lowRange, noSalary, onlyMinimum]), [
        fullRange,
      ]);
    });

    test('Strict salary without minimum only drops unverified ranges', () {
      const filters = DeckFilters(strictSalary: true);
      expect(filters.apply([fullRange, lowRange, noSalary, onlyMinimum]), [
        fullRange,
        lowRange,
      ]);
    });
  });

  group('#55 DeckFiltersProvider', () {
    test('Loads, blocks and unblocks companies', () async {
      final repo = FakeDeckFiltersRepository();
      final provider = buildDeckFiltersProvider(repository: repo);

      await provider.load('cand-1');
      expect(provider.blockedCompanies, isEmpty);

      expect(
        await provider.blockCompany(userId: 'cand-1', company: andes),
        isTrue,
      );
      expect(provider.isBlocked('emp-andes'), isTrue);
      expect(provider.filtersFor(null).blockedCompanyIds, {'emp-andes'});

      expect(
        await provider.unblockCompany(userId: 'cand-1', companyId: 'emp-andes'),
        isTrue,
      );
      expect(provider.blockedCompanies, isEmpty);
      expect(repo.snapshot, isEmpty);
    });

    test('Rolls back the strict salary switch when saving fails', () async {
      final repo = FakeDeckFiltersRepository();
      final provider = buildDeckFiltersProvider(repository: repo);
      await provider.load('cand-1');

      repo.shouldThrow = true;
      final ok = await provider.setStrictSalary(
        userId: 'cand-1',
        enabled: true,
      );

      expect(ok, isFalse);
      expect(provider.strictSalary, isFalse);
      expect(provider.error, isNotNull);
    });

    test('Does not refetch for the same user unless forced', () async {
      final repo = FakeDeckFiltersRepository();
      final provider = buildDeckFiltersProvider(repository: repo);
      await provider.load('cand-1');
      await provider.load('cand-1');
      expect(repo.fetchCount, 1);
      await provider.load('cand-1', forceRefresh: true);
      expect(repo.fetchCount, 2);
    });
  });

  group('#55 SwipesProvider with deck filters', () {
    test('Applies filters on load and drops a company on demand', () async {
      final swipes = buildSwipesProvider(
        swipesRepository: FakeSwipesRepository(),
        vacanciesRepository: FakeVacanciesRepository(
          vacantesIniciales: [fullRange, lowRange, noSalary],
        ),
      );

      await swipes.cargarDeckYSwipes(
        usuarioId: 'cand-1',
        filters: const DeckFilters(strictSalary: true),
      );
      expect(swipes.deck.map((v) => v.id), ['vac-full', 'vac-low']);

      swipes.excludeCompany('emp-andes');
      expect(swipes.deck.map((v) => v.id), ['vac-full']);
    });
  });

  group('#55 Deck filter screens', () {
    late FakeAuthProvider auth;
    late FakeDeckFiltersRepository repo;
    late DeckFiltersProvider filters;
    late SwipesProvider swipes;

    setUp(() {
      auth = FakeAuthProvider()
        ..setCandidate(
          nombre: 'Carlos Demo',
          email: 'carlos.demo@dreamjob.co',
          ciudad: 'Cali',
          candidateId: 'cand-1',
          salarioMinimo: 4000000,
        );
      repo = FakeDeckFiltersRepository(
        initialBlocked: [
          BlockedCompany(
            companyId: 'emp-andes',
            companyName: 'Andes Digital',
            companyMonogram: 'AD',
            blockedAt: DateTime(2026, 11, 20),
          ),
        ],
      );
      filters = buildDeckFiltersProvider(repository: repo);
      swipes = buildSwipesProvider(
        swipesRepository: FakeSwipesRepository(),
        vacanciesRepository: FakeVacanciesRepository(
          vacantesIniciales: [fullRange, lowRange],
        ),
      );
    });

    Widget wrap(Widget child) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<DeckFiltersProvider>.value(value: filters),
          ChangeNotifierProvider<SwipesProvider>.value(value: swipes),
        ],
        child: MaterialApp(home: child),
      );
    }

    testWidgets('Lists blocked companies and unblocks them', (tester) async {
      await tester.pumpWidget(wrap(const DeckFiltersScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Andes Digital'), findsOneWidget);
      expect(find.text('Bloqueada el 20/11/2026'), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_unblock_emp-andes')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('blocked_companies_empty')), findsOneWidget);
      expect(repo.snapshot, isEmpty);
    });

    testWidgets('Saves the strict salary switch', (tester) async {
      await tester.pumpWidget(wrap(const DeckFiltersScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('4.000.000'), findsOneWidget);
      await tester.tap(find.byKey(const Key('switch_strict_salary')));
      await tester.pumpAndSettle();

      expect(repo.strictSalary, isTrue);
      expect(filters.strictSalary, isTrue);
    });

    testWidgets(
      'Blocking from the job detail removes the company from the deck',
      (tester) async {
        await swipes.cargarDeckYSwipes(usuarioId: 'cand-1');
        expect(swipes.deck.length, 2);

        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const JobDetailScreen(vacancy: fullRange),
                    ),
                  ),
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_detail_block_company')));
        await tester.pumpAndSettle();
        expect(find.text('¿Bloquear a NovaTech Labs?'), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_confirm_block_company')));
        await tester.pumpAndSettle();

        expect(find.byType(JobDetailScreen), findsNothing);
        expect(filters.isBlocked('emp-nova'), isTrue);
        expect(swipes.deck.map((v) => v.id), ['vac-low']);
      },
    );
  });
}
