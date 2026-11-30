import 'dart:io';

import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/main.dart';
import 'package:dreamjob/features/swipes/presentation/providers/swipes_provider.dart';
import 'package:dreamjob/features/vacancies/presentation/providers/vacancies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes/fake_auth_repository.dart';
import 'fakes/fake_swipes_repository.dart';
import 'fakes/fake_vacancies_repository.dart';

void main() {
  for (final role in UserRole.values) {
    testWidgets('Restaura la sesión de ${role.name} y permite salir', (
      tester,
    ) async {
      final repository = _SessionRepository(role);
      final auth = AuthProvider(repository: repository);
      final vacancies = VacanciesProvider(repository: FakeVacanciesRepository());
      final swipes = SwipesProvider(
        swipesRepository: FakeSwipesRepository(),
        vacanciesRepository: FakeVacanciesRepository(),
      );
      addTearDown(auth.dispose);
      addTearDown(vacancies.dispose);
      addTearDown(swipes.dispose);
      await tester.pumpWidget(
        DreamJobApp(
          authProvider: auth,
          vacanciesProvider: vacancies,
          swipesProvider: swipes,
        ),
      );
      await tester.pumpAndSettle();

      expect(auth.role, role);
      expect(find.text('Perfil'), findsOneWidget);

      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();

      expect(find.text('Mi perfil'), findsOneWidget);
      expect(find.text('sesion@example.com'), findsOneWidget);
      if (role == UserRole.reclutador) {
        expect(find.text('Empresa de prueba'), findsOneWidget);
      }

      await tester.tap(find.byTooltip('Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(auth.isAuthenticated, isFalse);
      expect(repository.currentSession, isNull);
      expect(find.text('Iniciar sesión'), findsOneWidget);
    });
  }

  testWidgets('Fallo de red al restaurar termina Splash y conserva la sesión', (
    tester,
  ) async {
    final repository = _SessionRepository(UserRole.candidato)
      ..failProfile = true
      ..failSignOut = true;
    final auth = AuthProvider(repository: repository);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      DreamJobApp(
        authProvider: auth,
        vacanciesProvider: VacanciesProvider(
          repository: FakeVacanciesRepository(),
        ),
        swipesProvider: SwipesProvider(
          swipesRepository: FakeSwipesRepository(),
          vacanciesRepository: FakeVacanciesRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(auth.loading, isFalse);
    expect(auth.isAuthenticated, isFalse);
    expect(repository.signOutCalls, 0);
    expect(repository.currentSession, isNotNull);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.textContaining('No hay conexión'), findsOneWidget);

    repository.failProfile = false;
    await tester.pumpWidget(const SizedBox.shrink());
    final reopened = AuthProvider(repository: repository);
    addTearDown(reopened.dispose);
    await tester.pumpWidget(
      DreamJobApp(
        authProvider: reopened,
        vacanciesProvider: VacanciesProvider(
          repository: FakeVacanciesRepository(),
        ),
        swipesProvider: SwipesProvider(
          swipesRepository: FakeSwipesRepository(),
          vacanciesRepository: FakeVacanciesRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(reopened.role, UserRole.candidato);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Mi perfil'), findsOneWidget);
  });

  testWidgets('Fallo al cerrar sesión muestra error y permite reintentar', (
    tester,
  ) async {
    final repository = _SessionRepository(UserRole.candidato)
      ..failSignOut = true;
    final auth = AuthProvider(repository: repository);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      DreamJobApp(
        authProvider: auth,
        vacanciesProvider: VacanciesProvider(
          repository: FakeVacanciesRepository(),
        ),
        swipesProvider: SwipesProvider(
          swipesRepository: FakeSwipesRepository(),
          vacanciesRepository: FakeVacanciesRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(auth.loading, isFalse);
    expect(auth.isAuthenticated, isTrue);
    expect(repository.currentSession, isNotNull);
    expect(find.textContaining('No hay conexión'), findsOneWidget);

    repository.failSignOut = false;
    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(auth.isAuthenticated, isFalse);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}

class _SessionRepository extends FakeAuthRepository {
  _SessionRepository(UserRole role) {
    _session = Session(
      accessToken: 'test-token',
      tokenType: 'bearer',
      user: User(
        id: 'session-user',
        appMetadata: const {},
        userMetadata: {'role': role.name},
        aud: 'authenticated',
        createdAt: '2026-01-01T00:00:00Z',
      ),
    );
  }

  Session? _session;
  bool failProfile = false;
  bool failSignOut = false;
  int signOutCalls = 0;

  @override
  Session? get currentSession => _session;

  @override
  Future<Map<String, dynamic>> obtenerUsuario(String id) async {
    if (failProfile) throw const SocketException('Network unavailable');
    return {
      'id': id,
      'nombre': 'Usuario de prueba',
      'email': 'sesion@example.com',
      'ciudad': 'Cali',
      'fecha_nacimiento': '2000-01-01',
    };
  }

  @override
  Future<Map<String, dynamic>> obtenerReclutadorConEmpresa(String id) async => {
    'id': id,
    'nombre': 'Usuario de prueba',
    'email': 'sesion@example.com',
    'empresas': {
      'id': 'company',
      'nombre': 'Empresa de prueba',
      'descripcion': 'Descripción',
      'monograma': 'EP',
    },
  };

  @override
  Future<void> signOut() async {
    signOutCalls++;
    if (failSignOut) throw const SocketException('Network unavailable');
    _session = null;
  }
}
