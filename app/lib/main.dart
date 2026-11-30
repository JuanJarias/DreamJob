import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'applications/screens/matches_screen.dart';
import 'applications/screens/recruiter_applicants_screen.dart';
import 'applications/state/applications_provider.dart';
import 'auth/screens/complete_google_signup_screen.dart';
import 'auth/screens/login_screen.dart';
import 'auth/screens/register_candidate_screen.dart';
import 'auth/screens/register_recruiter_screen.dart';
import 'auth/screens/register_role_screen.dart';
import 'auth/screens/splash_screen.dart';
import 'auth/state/auth_provider.dart';
import 'career_agent/screens/ats_log_screen.dart';
import 'career_agent/screens/form_autofill_screen.dart';
import 'career_agent/screens/frequent_answers_screen.dart';
import 'career_agent/screens/tailor_documents_screen.dart';
import 'career_agent/state/documents_agent_provider.dart';
import 'career_agent/state/form_agent_provider.dart';
import 'deck_filters/screens/deck_filters_screen.dart';
import 'deck_filters/state/deck_filters_provider.dart';
import 'gmail/screens/verification_codes_screen.dart';
import 'gmail/state/verification_codes_provider.dart';
import 'home/home_shell.dart';
import 'notifications/screens/notifications_screen.dart';
import 'notifications/state/notifications_provider.dart';
import 'interviews/screens/interviews_screen.dart';
import 'interviews/screens/schedule_interview_screen.dart';
import 'interviews/state/interviews_provider.dart';
import 'profile/candidate_preferences_screen.dart';
import 'profile/edit_profile_screen.dart';
import 'profile/profile_summary_screen.dart';
import 'swipes/state/swipes_provider.dart';
import 'theme.dart';
import 'vacancies/data/models.dart';
import 'vacancies/screens/job_detail_screen.dart';
import 'vacancies/screens/vacancy_form_screen.dart';
import 'vacancies/state/vacancies_provider.dart';

Future<void> main() async {
  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
  );
  runApp(const DreamJobApp());
}

class DreamJobApp extends StatefulWidget {
  final AuthProvider? authProvider;
  final VacanciesProvider? vacanciesProvider;
  final SwipesProvider? swipesProvider;
  final ApplicationsProvider? applicationsProvider;
  final DeckFiltersProvider? deckFiltersProvider;
  final NotificationsProvider? notificationsProvider;
  final VerificationCodesProvider? verificationCodesProvider;
  final DocumentsAgentProvider? documentsAgentProvider;
  final FormAgentProvider? formAgentProvider;
  final InterviewsProvider? interviewsProvider;
  final String initialRoute;

  const DreamJobApp({
    super.key,
    this.authProvider,
    this.vacanciesProvider,
    this.swipesProvider,
    this.applicationsProvider,
    this.deckFiltersProvider,
    this.notificationsProvider,
    this.verificationCodesProvider,
    this.documentsAgentProvider,
    this.formAgentProvider,
    this.interviewsProvider,
    this.initialRoute = '/splash',
  });

  @override
  State<DreamJobApp> createState() => _DreamJobAppState();
}

class _DreamJobAppState extends State<DreamJobApp> {
  late final AuthProvider _authProvider;
  late final VacanciesProvider _vacanciesProvider;
  late final SwipesProvider _swipesProvider;
  late final ApplicationsProvider _applicationsProvider;
  late final DeckFiltersProvider _deckFiltersProvider;
  late final NotificationsProvider _notificationsProvider;
  late final VerificationCodesProvider _verificationCodesProvider;
  late final DocumentsAgentProvider _documentsAgentProvider;
  late final FormAgentProvider _formAgentProvider;
  late final InterviewsProvider _interviewsProvider;

  @override
  void initState() {
    super.initState();
    _authProvider = widget.authProvider ?? AuthProvider();
    _vacanciesProvider = widget.vacanciesProvider ?? VacanciesProvider();
    _swipesProvider = widget.swipesProvider ?? SwipesProvider();
    _applicationsProvider =
        widget.applicationsProvider ?? ApplicationsProvider();
    _deckFiltersProvider =
        widget.deckFiltersProvider ?? DeckFiltersProvider();
    _notificationsProvider =
        widget.notificationsProvider ?? NotificationsProvider();
    _verificationCodesProvider =
        widget.verificationCodesProvider ?? VerificationCodesProvider();
    _documentsAgentProvider =
        widget.documentsAgentProvider ?? DocumentsAgentProvider();
    _formAgentProvider = widget.formAgentProvider ?? FormAgentProvider();
    _interviewsProvider = widget.interviewsProvider ?? InterviewsProvider();
  }

  @override
  void dispose() {
    if (widget.authProvider == null) {
      _authProvider.dispose();
    }
    if (widget.vacanciesProvider == null) {
      _vacanciesProvider.dispose();
    }
    if (widget.swipesProvider == null) {
      _swipesProvider.dispose();
    }
    if (widget.applicationsProvider == null) {
      _applicationsProvider.dispose();
    }
    if (widget.deckFiltersProvider == null) {
      _deckFiltersProvider.dispose();
    }
    if (widget.notificationsProvider == null) {
      _notificationsProvider.dispose();
    }
    if (widget.verificationCodesProvider == null) {
      _verificationCodesProvider.dispose();
    }
    if (widget.documentsAgentProvider == null) {
      _documentsAgentProvider.dispose();
    }
    if (widget.formAgentProvider == null) {
      _formAgentProvider.dispose();
    }
    if (widget.interviewsProvider == null) {
      _interviewsProvider.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = buildDreamJobTheme();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<VacanciesProvider>.value(
          value: _vacanciesProvider,
        ),
        ChangeNotifierProvider<SwipesProvider>.value(value: _swipesProvider),
        ChangeNotifierProvider<ApplicationsProvider>.value(
          value: _applicationsProvider,
        ),
        ChangeNotifierProvider<DeckFiltersProvider>.value(
          value: _deckFiltersProvider,
        ),
        ChangeNotifierProvider<NotificationsProvider>.value(
          value: _notificationsProvider,
        ),
        ChangeNotifierProvider<VerificationCodesProvider>.value(
          value: _verificationCodesProvider,
        ),
        ChangeNotifierProvider<DocumentsAgentProvider>.value(
          value: _documentsAgentProvider,
        ),
        ChangeNotifierProvider<FormAgentProvider>.value(
          value: _formAgentProvider,
        ),
        ChangeNotifierProvider<InterviewsProvider>.value(
          value: _interviewsProvider,
        ),
      ],
      child: MaterialApp(
        title: 'DreamJob',
        debugShowCheckedModeBanner: false,
        theme: theme,
        darkTheme: theme,
        themeMode: ThemeMode.light,
        initialRoute: widget.initialRoute,
        routes: {
          '/splash': (context) => const SplashScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterRoleScreen(),
          '/register/candidato': (context) => const RegisterCandidateScreen(),
          '/register/reclutador': (context) => const RegisterRecruiterScreen(),
          '/register/google': (context) => const CompleteGoogleSignupScreen(),
          '/home': (context) => const HomeShell(),
          '/profile': (context) => const ProfileSummaryScreen(),
          '/profile/edit': (context) => const EditProfileScreen(),
          '/profile/preferences': (context) =>
              const CandidatePreferencesScreen(),
          '/profile/deck-filters': (context) => const DeckFiltersScreen(),
          '/profile/verification-codes': (context) =>
              const VerificationCodesScreen(),
          '/profile/frequent-answers': (context) =>
              const FrequentAnswersScreen(),
          '/profile/ats-log': (context) => const AtsLogScreen(),
          '/vacancies/new': (context) => const VacancyFormScreen(),
          '/matches': (context) => const MatchesScreen(),
          '/notifications': (context) => const NotificationsScreen(),
          '/interviews': (context) => const InterviewsScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/interviews/schedule') {
            final args = settings.arguments as ScheduleInterviewArguments?;
            if (args != null) {
              return MaterialPageRoute(
                builder: (context) => ScheduleInterviewScreen(args: args),
              );
            }
          }
          if (settings.name == '/vacancies/edit') {
            final vacante = settings.arguments as Vacancy?;
            return MaterialPageRoute(
              builder: (context) => VacancyFormScreen(vacancy: vacante),
            );
          }
          if (settings.name == '/agent/documents') {
            final vacante = settings.arguments as Vacancy?;
            if (vacante != null) {
              return MaterialPageRoute(
                builder: (context) => TailorDocumentsScreen(vacancy: vacante),
              );
            }
          }
          if (settings.name == '/agent/form') {
            return MaterialPageRoute(
              builder: (context) => FormAutofillScreen(
                vacancy: settings.arguments as Vacancy?,
              ),
            );
          }
          if (settings.name == '/vacancies/applicants') {
            final vacante = settings.arguments as Vacancy?;
            if (vacante != null) {
              return MaterialPageRoute(
                builder: (context) =>
                    RecruiterApplicantsScreen(vacancy: vacante),
              );
            }
          }
          if (settings.name == '/vacancies/detail') {
            final args = settings.arguments;
            if (args is JobDetailArguments) {
              return MaterialPageRoute(
                builder: (context) => JobDetailScreen(
                  vacancy: args.vacancy,
                  showActions: args.showActions,
                  application: args.application,
                ),
              );
            }
            if (args is Vacancy) {
              return MaterialPageRoute(
                builder: (context) => JobDetailScreen(vacancy: args),
              );
            }
          }
          return null;
        },
      ),
    );
  }
}
