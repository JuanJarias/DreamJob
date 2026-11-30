import 'dart:io';

import 'package:dreamjob/core/di/injection_container.dart';
import 'package:dreamjob/core/error/failure.dart';
import 'package:dreamjob/features/applications/presentation/providers/applications_provider.dart';
import 'package:dreamjob/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/career_agent/presentation/providers/documents_agent_provider.dart';
import 'package:dreamjob/features/career_agent/presentation/providers/form_agent_provider.dart';
import 'package:dreamjob/features/deck_filters/presentation/providers/deck_filters_provider.dart';
import 'package:dreamjob/features/gmail/presentation/providers/verification_codes_provider.dart';
import 'package:dreamjob/features/interviews/presentation/providers/interviews_provider.dart';
import 'package:dreamjob/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:dreamjob/features/swipes/presentation/providers/swipes_provider.dart';
import 'package:dreamjob/features/vacancies/data/repositories/vacancies_repository_impl.dart';
import 'package:dreamjob/features/vacancies/presentation/providers/vacancies_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'fakes/fake_vacancies_repository.dart';

List<File> _dartFiles(String layer) {
  return Directory('lib/features')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => f.path.contains('/$layer/'))
      .toList();
}

List<String> _importsOf(File file) {
  return RegExp(
    r"^import '([^']+)';",
    multiLine: true,
  ).allMatches(file.readAsStringSync()).map((m) => m.group(1)!).toList();
}

Map<String, List<String>> _violations(
  String layer,
  bool Function(String uri) forbidden,
) {
  final result = <String, List<String>>{};
  for (final file in _dartFiles(layer)) {
    final bad = _importsOf(file).where(forbidden).toList();
    if (bad.isNotEmpty) result[file.path] = bad;
  }
  return result;
}

void main() {
  group('Layer rules', () {
    test('Domain depends on nothing but itself and Dart', () {
      expect(
        _violations(
          'domain',
          (uri) =>
              uri.contains('/data/') ||
              uri.contains('/presentation/') ||
              uri.startsWith('package:flutter') ||
              uri.startsWith('package:supabase'),
        ),
        isEmpty,
      );
    });

    test('Presentation never imports the data layer or Supabase', () {
      expect(
        _violations(
          'presentation',
          (uri) => uri.contains('/data/') || uri.startsWith('package:supabase'),
        ),
        isEmpty,
      );
    });

    test('Providers talk to use cases, never to repositories', () {
      expect(
        _violations(
          'presentation/providers',
          (uri) => uri.contains('/repositories/'),
        ),
        isEmpty,
      );
    });
  });

  group('Dependency injection', () {
    test('Every provider resolves from the service locator', () {
      // AuthProvider listens to the Supabase session as soon as it is built,
      // so here it is only checked that it and its use cases are registered.
      expect(sl.isRegistered<AuthProvider>(), isTrue);
      expect(sl<SignInUseCase>(), isA<SignInUseCase>());
      expect(sl<VacanciesProvider>(), isA<VacanciesProvider>());
      expect(sl<SwipesProvider>(), isA<SwipesProvider>());
      expect(sl<ApplicationsProvider>(), isA<ApplicationsProvider>());
      expect(sl<InterviewsProvider>(), isA<InterviewsProvider>());
      expect(sl<DeckFiltersProvider>(), isA<DeckFiltersProvider>());
      expect(sl<NotificationsProvider>(), isA<NotificationsProvider>());
      expect(sl<VerificationCodesProvider>(), isA<VerificationCodesProvider>());
      expect(sl<DocumentsAgentProvider>(), isA<DocumentsAgentProvider>());
      expect(sl<FormAgentProvider>(), isA<FormAgentProvider>());
    });

    test('Providers are factories, so each screen tree gets its own', () {
      expect(
        identical(sl<VacanciesProvider>(), sl<VacanciesProvider>()),
        isFalse,
      );
    });
  });

  group('Repository implementations', () {
    test('Turn data source errors into a Failure with a readable message', () {
      final dataSource = FakeVacanciesRepository()
        ..shouldThrow = true
        ..errorToThrow = const PostgrestException(
          message: 'salario_max debe ser mayor',
        );
      final repository = VacanciesRepositoryImpl(dataSource);

      expect(
        repository.getActiveVacancies(),
        throwsA(
          isA<Failure>().having(
            (f) => f.message,
            'message',
            'El salario máximo no puede ser menor al salario mínimo',
          ),
        ),
      );
    });

    test('Leave the message empty when the cause is unknown', () async {
      final dataSource = FakeVacanciesRepository()
        ..shouldThrow = true
        ..errorToThrow = StateError('boom');
      final repository = VacanciesRepositoryImpl(dataSource);

      final failure = await repository.getActiveVacancies().then<Object?>(
        (_) => null,
        onError: (Object e) => e,
      );
      expect(failure, isA<Failure>());
      expect(failureMessage(failure!, fallback: 'fallback'), 'fallback');
    });
  });
}
