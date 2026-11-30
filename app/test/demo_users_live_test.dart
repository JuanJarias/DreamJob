import 'dart:io';
import 'package:dreamjob/features/applications/presentation/providers/applications_provider.dart';
import 'package:dreamjob/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/deck_filters/presentation/providers/deck_filters_provider.dart';
import 'package:dreamjob/features/interviews/presentation/providers/interviews_provider.dart';
import 'package:dreamjob/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:dreamjob/features/swipes/presentation/providers/swipes_provider.dart';
import 'package:dreamjob/features/vacancies/presentation/providers/vacancies_provider.dart';
import 'package:dreamjob/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'helpers/providers.dart';

class _LiveProviders {
  _LiveProviders()
    : auth = buildAuthProvider(repository: AuthRemoteDataSourceImpl()),
      vacancies = buildVacanciesProvider(),
      swipes = buildSwipesProvider(),
      applications = buildApplicationsProvider(),
      interviews = buildInterviewsProvider(),
      deckFilters = buildDeckFiltersProvider(),
      notifications = buildNotificationsProvider() {
    addTearDown(auth.dispose);
    addTearDown(vacancies.dispose);
    addTearDown(swipes.dispose);
    addTearDown(applications.dispose);
    addTearDown(interviews.dispose);
    addTearDown(deckFilters.dispose);
    addTearDown(notifications.dispose);
  }

  final AuthProvider auth;
  final VacanciesProvider vacancies;
  final SwipesProvider swipes;
  final ApplicationsProvider applications;
  final InterviewsProvider interviews;
  final DeckFiltersProvider deckFilters;
  final NotificationsProvider notifications;

  bool get anyLoading =>
      auth.loading ||
      vacancies.loading ||
      swipes.loading ||
      applications.loading ||
      interviews.loading ||
      deckFilters.loading ||
      notifications.loading;

  DreamJobApp buildApp() => DreamJobApp(
    authProvider: auth,
    vacanciesProvider: vacancies,
    swipesProvider: swipes,
    applicationsProvider: applications,
    interviewsProvider: interviews,
    deckFiltersProvider: deckFilters,
    notificationsProvider: notifications,
  );
}

Future<void> _pumpAppAndWaitForBackend(
  WidgetTester tester,
  _LiveProviders providers,
) async {
  await tester.pumpWidget(providers.buildApp());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.runAsync(() async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (providers.anyLoading && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  });
  await tester.pumpAndSettle();
}

void main() {
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  const candidateEmail = String.fromEnvironment(
    'DEMO_CANDIDATO_EMAIL',
    defaultValue: 'candidato.demo@dreamjob.app',
  );
  const recruiterEmail = String.fromEnvironment(
    'DEMO_RECLUTADOR_EMAIL',
    defaultValue: 'reclutador.demo@dreamjob.app',
  );
  const password = String.fromEnvironment('DEMO_PASSWORD');

  final hasLiveBackend =
      supabaseUrl.isNotEmpty && anonKey.isNotEmpty && password.isNotEmpty;

  group('Usuarios de demostración en Supabase real', () {
    setUpAll(() async {
      if (hasLiveBackend) {
        TestWidgetsFlutterBinding.ensureInitialized();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/shared_preferences'),
              (MethodCall methodCall) async {
                if (methodCall.method == 'getAll') {
                  return <String, Object>{};
                }
                return true;
              },
            );
        HttpOverrides.global = null;
        await Supabase.initialize(url: supabaseUrl, publishableKey: anonKey);
      }
    });

    tearDown(() async {
      if (hasLiveBackend) {
        await Supabase.instance.client.auth.signOut();
      }
    });

    testWidgets(
      'Candidato demo inicia sesión y ve su perfil y deck en Supabase',
      (WidgetTester tester) async {
        final providers = _LiveProviders();

        await tester.runAsync(() async {
          while (providers.auth.loading) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
          final ok = await providers.auth.signIn(candidateEmail, password);
          expect(ok, isTrue);
          final candidate = providers.auth.candidate!;
          await Future.wait([
            providers.deckFilters.load(candidate.id),
            providers.swipes.cargarDeckYSwipes(
              usuarioId: candidate.id,
              candidate: candidate,
            ),
            providers.applications.cargarPostulacionesYMatchesCandidato(
              candidate.id,
            ),
            providers.interviews.cargarEntrevistas(
              userId: candidate.id,
              role: UserRole.candidato,
            ),
            providers.notifications.start(candidate.id),
          ]);
        });

        await _pumpAppAndWaitForBackend(tester, providers);

        expect(providers.auth.isAuthenticated, isTrue);
        expect(providers.auth.role, UserRole.candidato);
        expect(providers.swipes.error, isNull);
        expect(providers.swipes.deck.length, greaterThanOrEqualTo(4));

        await tester.tap(find.text('Perfil'));
        await tester.pumpAndSettle();

        expect(find.text('Mi perfil'), findsOneWidget);
        expect(find.text(candidateEmail), findsOneWidget);
        expect(find.text('Candidato'), findsOneWidget);
        expect(find.text('Cali'), findsOneWidget);

        await tester.runAsync(() async {
          await providers.notifications.stop();
          await providers.auth.signOut();
        });
        await _pumpAppAndWaitForBackend(tester, providers);

        expect(providers.auth.isAuthenticated, isFalse);
        expect(find.text('Iniciar sesión'), findsOneWidget);
      },
      skip: !hasLiveBackend,
    );

    testWidgets(
      'Reclutador demo inicia sesión y ve su perfil, empresa y vacantes en Supabase',
      (WidgetTester tester) async {
        final providers = _LiveProviders();

        await tester.runAsync(() async {
          while (providers.auth.loading) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
          final ok = await providers.auth.signIn(recruiterEmail, password);
          expect(ok, isTrue);
          final recruiter = providers.auth.recruiter!;
          await Future.wait([
            providers.vacancies.cargarVacantesEmpresa(recruiter.empresa.id),
            providers.interviews.cargarEntrevistas(
              userId: recruiter.id,
              role: UserRole.reclutador,
              empresaId: recruiter.empresa.id,
            ),
            providers.notifications.start(recruiter.id),
          ]);
        });

        await _pumpAppAndWaitForBackend(tester, providers);

        expect(providers.auth.isAuthenticated, isTrue);
        expect(providers.auth.role, UserRole.reclutador);
        expect(providers.vacancies.error, isNull);
        expect(
          providers.vacancies.vacantesEmpresa.length,
          greaterThanOrEqualTo(4),
        );

        await tester.tap(find.text('Perfil'));
        await tester.pumpAndSettle();

        final empresa = providers.auth.recruiter!.empresa;
        expect(find.text('Mi perfil'), findsOneWidget);
        expect(find.text(recruiterEmail), findsOneWidget);
        expect(find.text('Reclutador'), findsOneWidget);
        expect(find.text(empresa.nombre), findsWidgets);
        expect(find.text(empresa.monograma), findsWidgets);
        expect(find.text('Monograma: ${empresa.monograma}'), findsOneWidget);

        await tester.runAsync(() async {
          await providers.notifications.stop();
          await providers.auth.signOut();
        });
        await _pumpAppAndWaitForBackend(tester, providers);

        expect(providers.auth.isAuthenticated, isFalse);
        expect(find.text('Iniciar sesión'), findsOneWidget);
      },
      skip: !hasLiveBackend,
    );
  });
}
