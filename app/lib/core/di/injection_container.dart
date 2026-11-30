import 'package:get_it/get_it.dart';
import '../../features/notifications/data/datasources/push_messaging_data_source.dart';
import '../../features/notifications/data/datasources/push_token_remote_data_source.dart';
import '../../features/notifications/data/repositories/push_repository_impl.dart';
import '../../features/notifications/domain/repositories/push_repository.dart';
import '../../features/notifications/domain/usecases/register_push_device_usecase.dart';
import '../../features/career_agent/data/datasources/form_automation_remote_data_source.dart';
import '../../features/career_agent/data/repositories/form_automation_repository_impl.dart';
import '../../features/career_agent/domain/repositories/form_automation_repository.dart';
import '../../features/career_agent/domain/usecases/fill_external_form_usecase.dart';
import '../../features/career_agent/domain/usecases/read_external_form_usecase.dart';
import '../../features/career_agent/presentation/providers/form_automation_provider.dart';
import '../../features/applications/data/datasources/applications_remote_data_source.dart';
import '../../features/applications/data/repositories/applications_repository_impl.dart';
import '../../features/applications/domain/repositories/applications_repository.dart';
import '../../features/applications/domain/usecases/evaluate_applicant_usecase.dart';
import '../../features/applications/domain/usecases/get_candidate_applications_usecase.dart';
import '../../features/applications/domain/usecases/get_user_matches_usecase.dart';
import '../../features/applications/domain/usecases/get_vacancy_applicants_usecase.dart';
import '../../features/applications/domain/usecases/update_application_status_usecase.dart';
import '../../features/applications/presentation/providers/applications_provider.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/connect_google_account_usecase.dart';
import '../../features/auth/domain/usecases/create_candidate_profile_usecase.dart';
import '../../features/auth/domain/usecases/find_candidate_profile_usecase.dart';
import '../../features/auth/domain/usecases/get_candidate_profile_usecase.dart';
import '../../features/auth/domain/usecases/get_current_session_usecase.dart';
import '../../features/auth/domain/usecases/get_recruiter_profile_usecase.dart';
import '../../features/auth/domain/usecases/register_recruiter_usecase.dart';
import '../../features/auth/domain/usecases/save_user_role_usecase.dart';
import '../../features/auth/domain/usecases/sign_in_usecase.dart';
import '../../features/auth/domain/usecases/sign_in_with_google_usecase.dart';
import '../../features/auth/domain/usecases/sign_out_usecase.dart';
import '../../features/auth/domain/usecases/sign_up_usecase.dart';
import '../../features/auth/domain/usecases/update_candidate_preferences_usecase.dart';
import '../../features/auth/domain/usecases/update_candidate_profile_usecase.dart';
import '../../features/auth/domain/usecases/update_recruiter_profile_usecase.dart';
import '../../features/auth/domain/usecases/watch_auth_changes_usecase.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/career_agent/data/datasources/career_agent_remote_data_source.dart';
import '../../features/career_agent/data/repositories/career_agent_repository_impl.dart';
import '../../features/career_agent/domain/repositories/career_agent_repository.dart';
import '../../features/career_agent/domain/usecases/delete_frequent_answer_usecase.dart';
import '../../features/career_agent/domain/usecases/draft_form_answers_usecase.dart';
import '../../features/career_agent/domain/usecases/extract_resume_text_usecase.dart';
import '../../features/career_agent/domain/usecases/get_ats_log_usecase.dart';
import '../../features/career_agent/domain/usecases/get_base_resume_usecase.dart';
import '../../features/career_agent/domain/usecases/get_frequent_answers_usecase.dart';
import '../../features/career_agent/domain/usecases/log_ats_action_usecase.dart';
import '../../features/career_agent/domain/usecases/save_base_resume_usecase.dart';
import '../../features/career_agent/domain/usecases/save_frequent_answer_usecase.dart';
import '../../features/career_agent/domain/usecases/save_tailored_documents_usecase.dart';
import '../../features/career_agent/domain/usecases/tailor_documents_usecase.dart';
import '../../features/career_agent/presentation/providers/documents_agent_provider.dart';
import '../../features/career_agent/presentation/providers/form_agent_provider.dart';
import '../../features/deck_filters/data/datasources/deck_filters_remote_data_source.dart';
import '../../features/deck_filters/data/repositories/deck_filters_repository_impl.dart';
import '../../features/deck_filters/domain/repositories/deck_filters_repository.dart';
import '../../features/deck_filters/domain/usecases/block_company_usecase.dart';
import '../../features/deck_filters/domain/usecases/get_blocked_companies_usecase.dart';
import '../../features/deck_filters/domain/usecases/get_strict_salary_filter_usecase.dart';
import '../../features/deck_filters/domain/usecases/unblock_company_usecase.dart';
import '../../features/deck_filters/domain/usecases/update_strict_salary_filter_usecase.dart';
import '../../features/deck_filters/presentation/providers/deck_filters_provider.dart';
import '../../features/gmail/data/datasources/gmail_remote_data_source.dart';
import '../../features/gmail/data/repositories/gmail_repository_impl.dart';
import '../../features/gmail/domain/repositories/gmail_repository.dart';
import '../../features/gmail/domain/usecases/get_recent_verification_codes_usecase.dart';
import '../../features/gmail/presentation/providers/verification_codes_provider.dart';
import '../../features/interviews/data/datasources/interviews_remote_data_source.dart';
import '../../features/interviews/data/repositories/interviews_repository_impl.dart';
import '../../features/interviews/domain/repositories/interviews_repository.dart';
import '../../features/interviews/domain/usecases/cancel_interview_usecase.dart';
import '../../features/interviews/domain/usecases/get_user_interviews_usecase.dart';
import '../../features/interviews/domain/usecases/mark_interview_completed_usecase.dart';
import '../../features/interviews/domain/usecases/reschedule_interview_usecase.dart';
import '../../features/interviews/domain/usecases/save_candidate_interview_note_usecase.dart';
import '../../features/interviews/domain/usecases/schedule_interview_usecase.dart';
import '../../features/interviews/presentation/providers/interviews_provider.dart';
import '../../features/notifications/data/datasources/notifications_remote_data_source.dart';
import '../../features/notifications/data/repositories/notifications_repository_impl.dart';
import '../../features/notifications/domain/repositories/notifications_repository.dart';
import '../../features/notifications/domain/usecases/get_notifications_usecase.dart';
import '../../features/notifications/domain/usecases/mark_all_notifications_as_read_usecase.dart';
import '../../features/notifications/domain/usecases/mark_notification_as_read_usecase.dart';
import '../../features/notifications/domain/usecases/watch_incoming_notifications_usecase.dart';
import '../../features/notifications/presentation/providers/notifications_provider.dart';
import '../../features/swipes/data/datasources/swipes_remote_data_source.dart';
import '../../features/swipes/data/repositories/swipes_repository_impl.dart';
import '../../features/swipes/domain/repositories/swipes_repository.dart';
import '../../features/swipes/domain/usecases/delete_swipe_usecase.dart';
import '../../features/swipes/domain/usecases/get_candidate_swipes_usecase.dart';
import '../../features/swipes/domain/usecases/register_swipe_usecase.dart';
import '../../features/swipes/presentation/providers/swipes_provider.dart';
import '../../features/vacancies/data/datasources/vacancies_remote_data_source.dart';
import '../../features/vacancies/data/repositories/vacancies_repository_impl.dart';
import '../../features/vacancies/domain/repositories/vacancies_repository.dart';
import '../../features/vacancies/domain/usecases/change_vacancy_status_usecase.dart';
import '../../features/vacancies/domain/usecases/create_vacancy_usecase.dart';
import '../../features/vacancies/domain/usecases/get_active_vacancies_usecase.dart';
import '../../features/vacancies/domain/usecases/get_company_vacancies_usecase.dart';
import '../../features/vacancies/domain/usecases/get_technology_catalog_usecase.dart';
import '../../features/vacancies/domain/usecases/get_vacancy_by_id_usecase.dart';
import '../../features/vacancies/domain/usecases/update_vacancy_usecase.dart';
import '../../features/vacancies/presentation/providers/vacancies_provider.dart';

/// Service locator shared by the whole app.
final sl = GetIt.instance;

/// Registers every layer from the inside out: data sources, repositories and
/// use cases are singletons because they keep no state, while each provider
/// is a factory so every screen tree gets its own state.
void initDependencies() {
  if (sl.isRegistered<AuthProvider>()) return;

  // Applications
  sl.registerLazySingleton<ApplicationsRemoteDataSource>(
    () => ApplicationsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<ApplicationsRepository>(
    () => ApplicationsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => EvaluateApplicantUseCase(sl()));
  sl.registerLazySingleton(() => GetCandidateApplicationsUseCase(sl()));
  sl.registerLazySingleton(() => GetUserMatchesUseCase(sl()));
  sl.registerLazySingleton(() => GetVacancyApplicantsUseCase(sl()));
  sl.registerLazySingleton(() => UpdateApplicationStatusUseCase(sl()));

  // Auth
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
  sl.registerLazySingleton(() => ConnectGoogleAccountUseCase(sl()));
  sl.registerLazySingleton(() => CreateCandidateProfileUseCase(sl()));
  sl.registerLazySingleton(() => FindCandidateProfileUseCase(sl()));
  sl.registerLazySingleton(() => GetCandidateProfileUseCase(sl()));
  sl.registerLazySingleton(() => GetCurrentSessionUseCase(sl()));
  sl.registerLazySingleton(() => GetRecruiterProfileUseCase(sl()));
  sl.registerLazySingleton(() => RegisterRecruiterUseCase(sl()));
  sl.registerLazySingleton(() => SaveUserRoleUseCase(sl()));
  sl.registerLazySingleton(() => SignInUseCase(sl()));
  sl.registerLazySingleton(() => SignInWithGoogleUseCase(sl()));
  sl.registerLazySingleton(() => SignOutUseCase(sl(), sl()));
  sl.registerLazySingleton(() => SignUpUseCase(sl()));
  sl.registerLazySingleton(() => UpdateCandidatePreferencesUseCase(sl()));
  sl.registerLazySingleton(() => UpdateCandidateProfileUseCase(sl()));
  sl.registerLazySingleton(() => UpdateRecruiterProfileUseCase(sl()));
  sl.registerLazySingleton(() => WatchAuthChangesUseCase(sl()));

  // Career agent
  sl.registerLazySingleton<CareerAgentRemoteDataSource>(
    () => CareerAgentRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<CareerAgentRepository>(
    () => CareerAgentRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => DeleteFrequentAnswerUseCase(sl()));
  sl.registerLazySingleton(() => DraftFormAnswersUseCase(sl()));
  sl.registerLazySingleton(() => ExtractResumeTextUseCase(sl()));
  sl.registerLazySingleton(() => GetAtsLogUseCase(sl()));
  sl.registerLazySingleton(() => GetBaseResumeUseCase(sl()));
  sl.registerLazySingleton(() => GetFrequentAnswersUseCase(sl()));
  sl.registerLazySingleton(() => LogAtsActionUseCase(sl()));
  sl.registerLazySingleton(() => SaveBaseResumeUseCase(sl()));
  sl.registerLazySingleton(() => SaveFrequentAnswerUseCase(sl()));
  sl.registerLazySingleton(() => SaveTailoredDocumentsUseCase(sl()));
  sl.registerLazySingleton(() => TailorDocumentsUseCase(sl()));

  // Form automation (Playwright worker)
  sl.registerLazySingleton<FormAutomationRemoteDataSource>(
    () => FormAutomationRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<FormAutomationRepository>(
    () => FormAutomationRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => ReadExternalFormUseCase(sl()));
  sl.registerLazySingleton(() => FillExternalFormUseCase(sl()));

  // Deck filters
  sl.registerLazySingleton<DeckFiltersRemoteDataSource>(
    () => DeckFiltersRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<DeckFiltersRepository>(
    () => DeckFiltersRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => BlockCompanyUseCase(sl()));
  sl.registerLazySingleton(() => GetBlockedCompaniesUseCase(sl()));
  sl.registerLazySingleton(() => GetStrictSalaryFilterUseCase(sl()));
  sl.registerLazySingleton(() => UnblockCompanyUseCase(sl()));
  sl.registerLazySingleton(() => UpdateStrictSalaryFilterUseCase(sl()));

  // Gmail
  sl.registerLazySingleton<GmailRemoteDataSource>(
    () => GmailRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<GmailRepository>(() => GmailRepositoryImpl(sl()));
  sl.registerLazySingleton(() => GetRecentVerificationCodesUseCase(sl()));

  // Interviews
  sl.registerLazySingleton<InterviewsRemoteDataSource>(
    () => InterviewsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<InterviewsRepository>(
    () => InterviewsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => CancelInterviewUseCase(sl()));
  sl.registerLazySingleton(() => GetUserInterviewsUseCase(sl()));
  sl.registerLazySingleton(() => MarkInterviewCompletedUseCase(sl()));
  sl.registerLazySingleton(() => RescheduleInterviewUseCase(sl()));
  sl.registerLazySingleton(() => SaveCandidateInterviewNoteUseCase(sl()));
  sl.registerLazySingleton(() => ScheduleInterviewUseCase(sl()));

  // Notifications
  sl.registerLazySingleton<PushMessagingDataSource>(
    () => PushMessagingDataSourceImpl(),
  );
  sl.registerLazySingleton<PushTokenRemoteDataSource>(
    () => PushTokenRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<PushRepository>(
    () => PushRepositoryImpl(sl(), sl()),
  );
  sl.registerLazySingleton(() => RegisterPushDeviceUseCase(sl()));
  sl.registerLazySingleton<NotificationsRemoteDataSource>(
    () => NotificationsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetNotificationsUseCase(sl()));
  sl.registerLazySingleton(() => MarkAllNotificationsAsReadUseCase(sl()));
  sl.registerLazySingleton(() => MarkNotificationAsReadUseCase(sl()));
  sl.registerLazySingleton(() => WatchIncomingNotificationsUseCase(sl()));

  // Swipes
  sl.registerLazySingleton<SwipesRemoteDataSource>(
    () => SwipesRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<SwipesRepository>(() => SwipesRepositoryImpl(sl()));
  sl.registerLazySingleton(() => DeleteSwipeUseCase(sl()));
  sl.registerLazySingleton(() => GetCandidateSwipesUseCase(sl()));
  sl.registerLazySingleton(() => RegisterSwipeUseCase(sl()));

  // Vacancies
  sl.registerLazySingleton<VacanciesRemoteDataSource>(
    () => VacanciesRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<VacanciesRepository>(
    () => VacanciesRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => ChangeVacancyStatusUseCase(sl()));
  sl.registerLazySingleton(() => CreateVacancyUseCase(sl()));
  sl.registerLazySingleton(() => GetActiveVacanciesUseCase(sl()));
  sl.registerLazySingleton(() => GetCompanyVacanciesUseCase(sl()));
  sl.registerLazySingleton(() => GetTechnologyCatalogUseCase(sl()));
  sl.registerLazySingleton(() => GetVacancyByIdUseCase(sl()));
  sl.registerLazySingleton(() => UpdateVacancyUseCase(sl()));

  // State holders
  sl.registerFactory(
    () => FormAutomationProvider(
      readExternalForm: sl(),
      fillExternalForm: sl(),
      logAtsAction: sl(),
    ),
  );
  sl.registerFactory(
    () => ApplicationsProvider(
      getCandidateApplications: sl(),
      getUserMatches: sl(),
      getVacancyApplicants: sl(),
      evaluateApplicant: sl(),
      updateApplicationStatus: sl(),
    ),
  );
  sl.registerFactory(
    () => AuthProvider(
      getCurrentSession: sl(),
      watchAuthChanges: sl(),
      signIn: sl(),
      signUp: sl(),
      signOut: sl(),
      signInWithGoogle: sl(),
      connectGoogleAccount: sl(),
      findCandidateProfile: sl(),
      saveUserRole: sl(),
      createCandidateProfile: sl(),
      getCandidateProfile: sl(),
      getRecruiterProfile: sl(),
      registerRecruiter: sl(),
      updateCandidateProfile: sl(),
      updateCandidatePreferences: sl(),
      updateRecruiterProfile: sl(),
    ),
  );
  sl.registerFactory(
    () => DocumentsAgentProvider(
      getBaseResume: sl(),
      saveBaseResume: sl(),
      extractResumeText: sl(),
      tailorDocuments: sl(),
      saveTailoredDocuments: sl(),
      logAtsAction: sl(),
    ),
  );
  sl.registerFactory(
    () => FormAgentProvider(
      getFrequentAnswers: sl(),
      saveFrequentAnswer: sl(),
      deleteFrequentAnswer: sl(),
      draftFormAnswers: sl(),
      logAtsAction: sl(),
      getAtsLog: sl(),
    ),
  );
  sl.registerFactory(
    () => DeckFiltersProvider(
      getBlockedCompanies: sl(),
      getStrictSalaryFilter: sl(),
      blockCompany: sl(),
      unblockCompany: sl(),
      updateStrictSalaryFilter: sl(),
    ),
  );
  sl.registerFactory(
    () => VerificationCodesProvider(getRecentVerificationCodes: sl()),
  );
  sl.registerFactory(
    () => InterviewsProvider(
      getUserInterviews: sl(),
      scheduleInterview: sl(),
      rescheduleInterview: sl(),
      cancelInterview: sl(),
      markInterviewCompleted: sl(),
      saveCandidateInterviewNote: sl(),
    ),
  );
  sl.registerFactory(
    () => NotificationsProvider(
      watchIncomingNotifications: sl(),
      getNotifications: sl(),
      markNotificationAsRead: sl(),
      markAllNotificationsAsRead: sl(),
      registerPushDevice: sl(),
    ),
  );
  sl.registerFactory(
    () => SwipesProvider(
      getActiveVacancies: sl(),
      getCandidateSwipes: sl(),
      registerSwipe: sl(),
      deleteSwipe: sl(),
    ),
  );
  sl.registerFactory(
    () => VacanciesProvider(
      getTechnologyCatalog: sl(),
      getCompanyVacancies: sl(),
      createVacancy: sl(),
      updateVacancy: sl(),
      changeVacancyStatus: sl(),
    ),
  );
}
