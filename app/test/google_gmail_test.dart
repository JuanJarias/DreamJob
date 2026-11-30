import 'dart:async';
import 'dart:convert';

import 'package:dreamjob/features/auth/domain/entities/profiles.dart';
import 'package:dreamjob/features/auth/presentation/screens/complete_google_signup_screen.dart';
import 'package:dreamjob/features/auth/presentation/screens/login_screen.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/gmail/data/datasources/gmail_remote_data_source.dart';
import 'package:dreamjob/features/gmail/data/gmail_api_exception.dart';
import 'package:dreamjob/features/gmail/domain/entities/verification_email.dart';
import 'package:dreamjob/features/gmail/domain/services/otp_extractor.dart';
import 'package:dreamjob/features/gmail/presentation/screens/verification_codes_screen.dart';
import 'package:dreamjob/features/gmail/presentation/providers/verification_codes_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'fakes/fake_auth_repository.dart';
import 'helpers/providers.dart';

/// Emits the Supabase events that follow the Google consent screen.
class GoogleFakeAuthRepository extends FakeAuthRepository {
  GoogleFakeAuthRepository({this.googleUserId = 'google-user-1'});

  final String googleUserId;
  final StreamController<AuthState> _events =
      StreamController<AuthState>.broadcast();
  final List<String> savedRoles = [];
  Map<String, dynamic> googleMetadata = {
    'full_name': 'Laura Gómez',
    'email': 'laura@gmail.com',
  };

  @override
  Stream<AuthState> get authStateChanges => _events.stream;

  @override
  Future<void> signInWithGoogle() async {
    final user = User(
      id: googleUserId,
      appMetadata: const {
        'provider': 'google',
        'providers': ['google'],
      },
      userMetadata: googleMetadata,
      aud: 'authenticated',
      createdAt: DateTime(2026, 11, 29).toIso8601String(),
      email: 'laura@gmail.com',
    );
    final session = Session(
      accessToken: 'supabase-jwt',
      tokenType: 'bearer',
      user: user,
      providerToken: 'google-access-token',
    );
    scheduleMicrotask(
      () => _events.add(AuthState(AuthChangeEvent.signedIn, session)),
    );
  }

  @override
  Future<void> saveRoleMetadata(String role) async {
    savedRoles.add(role);
    googleMetadata = {...googleMetadata, 'role': role};
  }
}

class FakeGmailRepository implements GmailRemoteDataSource {
  FakeGmailRepository(this.result);

  final List<VerificationEmail> result;
  String? lastToken;

  @override
  Future<List<VerificationEmail>> fetchRecentVerificationCodes(
    String accessToken,
  ) async {
    lastToken = accessToken;
    return result;
  }
}

Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('#51 extractVerificationCode', () {
    test('Finds Spanish and English codes', () {
      expect(
        extractVerificationCode('Tu código de verificación es 482913'),
        '482913',
      );
      expect(
        extractVerificationCode('Your verification code is 123 456.'),
        '123456',
      );
      expect(
        extractVerificationCode('748201 es tu código para Computrabajo'),
        '748201',
      );
      expect(extractVerificationCode('OTP: 9921'), '9921');
    });

    test('Ignores years, dates and emails without a keyword', () {
      expect(
        extractVerificationCode('Código de acceso enviado el 29/11/2026'),
        isNull,
      );
      expect(extractVerificationCode('Verificación de cuenta 2026'), isNull);
      expect(
        extractVerificationCode('Tu entrevista es el martes a las 1530'),
        isNull,
      );
    });
  });

  group('#51 GmailRemoteDataSourceImpl', () {
    test('Reads metadata and keeps only messages with a code', () async {
      final requests = <Uri>[];
      final client = MockClient((request) async {
        requests.add(request.url);
        expect(request.headers['Authorization'], 'Bearer google-access-token');
        if (request.url.path.endsWith('/messages')) {
          return http.Response(
            jsonEncode({
              'messages': [
                {'id': 'm1'},
                {'id': 'm2'},
                {'id': 'm3'},
              ],
            }),
            200,
          );
        }
        final id = request.url.pathSegments.last;
        final data = {
          'm1': {
            'subject': 'Código de verificación',
            'snippet': 'Usa el código 482913 para continuar',
            'from': 'Computrabajo <no-reply@computrabajo.com>',
            'date': '1764400000000',
          },
          'm2': {
            'subject': 'Your verification code',
            'snippet': 'Your code is 551 203',
            'from': '"Workday" <noreply@workday.com>',
            'date': '1764410000000',
          },
          'm3': {
            'subject': 'Boletín semanal',
            'snippet': 'Nuevas vacantes de verificación de calidad',
            'from': 'news@empleos.co',
            'date': '1764420000000',
          },
        }[id]!;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'id': id,
              'internalDate': data['date'],
              'snippet': data['snippet'],
              'payload': {
                'headers': [
                  {'name': 'From', 'value': data['from']},
                  {'name': 'Subject', 'value': data['subject']},
                ],
              },
            }),
          ),
          200,
        );
      });

      final repo = GmailRemoteDataSourceImpl(client: client);
      final codes = await repo.fetchRecentVerificationCodes(
        'google-access-token',
      );

      expect(codes.map((c) => c.code), ['551203', '482913']);
      expect(codes.first.sender, 'Workday');
      expect(codes.last.sender, 'Computrabajo');
      expect(
        requests.first.queryParameters['q'],
        GmailRemoteDataSourceImpl.searchQuery,
      );
      expect(requests.length, 4);
    });

    test('Turns an expired token into an unauthorized error', () async {
      final repo = GmailRemoteDataSourceImpl(
        client: MockClient((_) async => http.Response('expired', 401)),
      );
      expect(
        () => repo.fetchRecentVerificationCodes('old'),
        throwsA(
          isA<GmailApiException>().having(
            (e) => e.isUnauthorized,
            'isUnauthorized',
            isTrue,
          ),
        ),
      );
    });
  });

  group('#51 VerificationCodesProvider', () {
    test('Asks to connect Google when there is no token', () async {
      final provider = buildVerificationCodesProvider(
        repository: FakeGmailRepository(const []),
      );
      await provider.load(null);
      expect(provider.needsGoogleConnection, isTrue);
    });

    test('Asks to reconnect when Gmail rejects the token', () async {
      final provider = buildVerificationCodesProvider(
        repository: GmailRemoteDataSourceImpl(
          client: MockClient((_) async => http.Response('denied', 403)),
        ),
      );
      await provider.load('expired-token');
      expect(provider.needsGoogleConnection, isTrue);
      expect(provider.error, contains('Vuelve a conectar'));
    });
  });

  group('#51 AuthProvider with Google', () {
    test('A new Google account must complete the candidate profile', () async {
      final repo = GoogleFakeAuthRepository();
      final auth = buildAuthProvider(repository: repo);
      await _settle();

      expect(await auth.signInWithGoogle(), isTrue);
      await _settle();

      expect(auth.isAuthenticated, isFalse);
      expect(auth.pendingGoogleSignup?.nombre, 'Laura Gómez');
      expect(auth.pendingGoogleSignup?.email, 'laura@gmail.com');
      expect(auth.googleAccessToken, 'google-access-token');

      final ok = await auth.completeGoogleSignup(
        ciudad: 'Cali',
        fechaNacimiento: DateTime(2001, 3, 4),
      );

      expect(ok, isTrue);
      expect(auth.role, UserRole.candidato);
      expect(auth.candidate?.email, 'laura@gmail.com');
      expect(auth.pendingGoogleSignup, isNull);
      expect(repo.savedRoles, ['candidato']);
      expect(await repo.fetchCandidateIfExists('google-user-1'), isNotNull);
      auth.dispose();
    });

    test('A returning Google candidate goes straight in', () async {
      final repo = GoogleFakeAuthRepository();
      await repo.crearUsuario({
        'id': 'google-user-1',
        'nombre': 'Laura Gómez',
        'email': 'laura@gmail.com',
        'ciudad': 'Cali',
        'fecha_nacimiento': '2001-03-04',
      });
      final auth = buildAuthProvider(repository: repo);
      await _settle();

      await auth.signInWithGoogle();
      await _settle();

      expect(auth.role, UserRole.candidato);
      expect(auth.candidate?.ciudad, 'Cali');
      expect(auth.pendingGoogleSignup, isNull);
      auth.dispose();
    });
  });

  group('#51 Google screens', () {
    testWidgets('Login with Google opens the profile completion step', (
      tester,
    ) async {
      final auth = buildAuthProvider(repository: GoogleFakeAuthRepository());
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
            home: const LoginScreen(),
            routes: {
              '/register/google': (_) => const CompleteGoogleSignupScreen(),
              '/home': (_) => const Scaffold(body: Text('HOME')),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_google_sign_in')));
      await tester.tap(find.byKey(const Key('btn_google_sign_in')));
      await tester.pumpAndSettle();

      expect(find.byType(CompleteGoogleSignupScreen), findsOneWidget);
      expect(find.text('Laura Gómez'), findsOneWidget);

      final submit = find.text('Crear cuenta de candidato');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Este campo es obligatorio'), findsOneWidget);
      expect(
        find.text('La fecha de nacimiento es obligatoria'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextFormField).first, 'Cali');
      await tester.tap(find.byType(TextFormField).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aceptar'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('HOME'), findsOneWidget);
      expect(auth.role, UserRole.candidato);
    });

    testWidgets('Verification codes screen asks to connect, then lists codes', (
      tester,
    ) async {
      final repo = GoogleFakeAuthRepository();
      final auth = buildAuthProvider(repository: repo);
      final gmail = FakeGmailRepository([
        VerificationEmail(
          id: 'm1',
          sender: 'Computrabajo',
          subject: 'Código de verificación',
          code: '482913',
          receivedAt: DateTime(2026, 11, 29, 9, 15),
        ),
      ]);
      final codes = buildVerificationCodesProvider(repository: gmail);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<VerificationCodesProvider>.value(
              value: codes,
            ),
          ],
          child: const MaterialApp(home: VerificationCodesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('connect_google_card')), findsOneWidget);

      await auth.signInWithGoogle();
      await tester.pumpAndSettle();

      expect(gmail.lastToken, 'google-access-token');
      expect(find.text('482913'), findsOneWidget);
      expect(find.text('Computrabajo'), findsOneWidget);
    });
  });
}
