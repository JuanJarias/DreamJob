import 'package:dreamjob/features/notifications/data/repositories/push_repository_impl.dart';
import 'package:dreamjob/features/notifications/domain/repositories/push_repository.dart';
import 'package:dreamjob/features/notifications/domain/usecases/register_push_device_usecase.dart';
import '../fakes/fake_push.dart';
import 'package:dreamjob/features/career_agent/data/datasources/form_automation_remote_data_source.dart';
import 'package:dreamjob/features/career_agent/data/repositories/form_automation_repository_impl.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/extract_resume_text_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/fill_external_form_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/read_external_form_usecase.dart';
import 'package:dreamjob/features/career_agent/presentation/providers/form_automation_provider.dart';
import 'package:dreamjob/features/applications/data/datasources/applications_remote_data_source.dart';
import 'package:dreamjob/features/applications/data/repositories/applications_repository_impl.dart';
import 'package:dreamjob/features/applications/domain/usecases/evaluate_applicant_usecase.dart';
import 'package:dreamjob/features/applications/domain/usecases/get_candidate_applications_usecase.dart';
import 'package:dreamjob/features/applications/domain/usecases/get_user_matches_usecase.dart';
import 'package:dreamjob/features/applications/domain/usecases/get_vacancy_applicants_usecase.dart';
import 'package:dreamjob/features/applications/domain/usecases/update_application_status_usecase.dart';
import 'package:dreamjob/features/applications/presentation/providers/applications_provider.dart';
import 'package:dreamjob/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:dreamjob/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:dreamjob/features/auth/domain/usecases/connect_google_account_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/create_candidate_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/find_candidate_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/get_candidate_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/get_current_session_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/get_recruiter_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/register_recruiter_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/save_user_role_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/sign_in_with_google_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/sign_out_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/update_candidate_preferences_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/update_candidate_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/update_recruiter_profile_usecase.dart';
import 'package:dreamjob/features/auth/domain/usecases/watch_auth_changes_usecase.dart';
import 'package:dreamjob/features/auth/presentation/providers/auth_provider.dart';
import 'package:dreamjob/features/career_agent/data/datasources/career_agent_remote_data_source.dart';
import 'package:dreamjob/features/career_agent/data/repositories/career_agent_repository_impl.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/delete_frequent_answer_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/draft_form_answers_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/get_ats_log_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/get_base_resume_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/get_frequent_answers_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/log_ats_action_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/save_base_resume_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/save_frequent_answer_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/save_tailored_documents_usecase.dart';
import 'package:dreamjob/features/career_agent/domain/usecases/tailor_documents_usecase.dart';
import 'package:dreamjob/features/career_agent/presentation/providers/documents_agent_provider.dart';
import 'package:dreamjob/features/career_agent/presentation/providers/form_agent_provider.dart';
import 'package:dreamjob/features/deck_filters/data/datasources/deck_filters_remote_data_source.dart';
import 'package:dreamjob/features/deck_filters/data/repositories/deck_filters_repository_impl.dart';
import 'package:dreamjob/features/deck_filters/domain/usecases/block_company_usecase.dart';
import 'package:dreamjob/features/deck_filters/domain/usecases/get_blocked_companies_usecase.dart';
import 'package:dreamjob/features/deck_filters/domain/usecases/get_strict_salary_filter_usecase.dart';
import 'package:dreamjob/features/deck_filters/domain/usecases/unblock_company_usecase.dart';
import 'package:dreamjob/features/deck_filters/domain/usecases/update_strict_salary_filter_usecase.dart';
import 'package:dreamjob/features/deck_filters/presentation/providers/deck_filters_provider.dart';
import 'package:dreamjob/features/gmail/data/datasources/gmail_remote_data_source.dart';
import 'package:dreamjob/features/gmail/data/repositories/gmail_repository_impl.dart';
import 'package:dreamjob/features/gmail/domain/usecases/get_recent_verification_codes_usecase.dart';
import 'package:dreamjob/features/gmail/presentation/providers/verification_codes_provider.dart';
import 'package:dreamjob/features/interviews/data/datasources/interviews_remote_data_source.dart';
import 'package:dreamjob/features/interviews/data/repositories/interviews_repository_impl.dart';
import 'package:dreamjob/features/interviews/domain/usecases/cancel_interview_usecase.dart';
import 'package:dreamjob/features/interviews/domain/usecases/get_user_interviews_usecase.dart';
import 'package:dreamjob/features/interviews/domain/usecases/mark_interview_completed_usecase.dart';
import 'package:dreamjob/features/interviews/domain/usecases/reschedule_interview_usecase.dart';
import 'package:dreamjob/features/interviews/domain/usecases/save_candidate_interview_note_usecase.dart';
import 'package:dreamjob/features/interviews/domain/usecases/schedule_interview_usecase.dart';
import 'package:dreamjob/features/interviews/presentation/providers/interviews_provider.dart';
import 'package:dreamjob/features/notifications/data/datasources/notifications_remote_data_source.dart';
import 'package:dreamjob/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:dreamjob/features/notifications/domain/usecases/get_notifications_usecase.dart';
import 'package:dreamjob/features/notifications/domain/usecases/mark_all_notifications_as_read_usecase.dart';
import 'package:dreamjob/features/notifications/domain/usecases/mark_notification_as_read_usecase.dart';
import 'package:dreamjob/features/notifications/domain/usecases/watch_incoming_notifications_usecase.dart';
import 'package:dreamjob/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:dreamjob/features/swipes/data/datasources/swipes_remote_data_source.dart';
import 'package:dreamjob/features/swipes/data/repositories/swipes_repository_impl.dart';
import 'package:dreamjob/features/swipes/domain/usecases/delete_swipe_usecase.dart';
import 'package:dreamjob/features/swipes/domain/usecases/get_candidate_swipes_usecase.dart';
import 'package:dreamjob/features/swipes/domain/usecases/register_swipe_usecase.dart';
import 'package:dreamjob/features/swipes/presentation/providers/swipes_provider.dart';
import 'package:dreamjob/features/vacancies/data/datasources/vacancies_remote_data_source.dart';
import 'package:dreamjob/features/vacancies/data/repositories/vacancies_repository_impl.dart';
import 'package:dreamjob/features/vacancies/domain/usecases/change_vacancy_status_usecase.dart';
import 'package:dreamjob/features/vacancies/domain/usecases/create_vacancy_usecase.dart';
import 'package:dreamjob/features/vacancies/domain/usecases/get_active_vacancies_usecase.dart';
import 'package:dreamjob/features/vacancies/domain/usecases/get_company_vacancies_usecase.dart';
import 'package:dreamjob/features/vacancies/domain/usecases/get_technology_catalog_usecase.dart';
import 'package:dreamjob/features/vacancies/domain/usecases/update_vacancy_usecase.dart';
import 'package:dreamjob/features/vacancies/presentation/providers/vacancies_provider.dart';

/// Builds providers the same way the app does (data source, repository,
/// use cases), so tests only swap the data source for a fake. A missing data
/// source falls back to the real Supabase one.
ApplicationsProvider buildApplicationsProvider({
  ApplicationsRemoteDataSource? repository,
}) {
  final applications = ApplicationsRepositoryImpl(
    repository ?? ApplicationsRemoteDataSourceImpl(),
  );
  return ApplicationsProvider(
    getCandidateApplications: GetCandidateApplicationsUseCase(applications),
    getUserMatches: GetUserMatchesUseCase(applications),
    getVacancyApplicants: GetVacancyApplicantsUseCase(applications),
    evaluateApplicant: EvaluateApplicantUseCase(applications),
    updateApplicationStatus: UpdateApplicationStatusUseCase(applications),
  );
}

AuthProvider buildAuthProvider({
  AuthRemoteDataSource? repository,
  PushRepository? push,
}) {
  final auth = AuthRepositoryImpl(repository ?? AuthRemoteDataSourceImpl());
  return AuthProvider(
    getCurrentSession: GetCurrentSessionUseCase(auth),
    watchAuthChanges: WatchAuthChangesUseCase(auth),
    signIn: SignInUseCase(auth),
    signUp: SignUpUseCase(auth),
    signOut: SignOutUseCase(auth, push ?? buildFakePush()),
    signInWithGoogle: SignInWithGoogleUseCase(auth),
    connectGoogleAccount: ConnectGoogleAccountUseCase(auth),
    findCandidateProfile: FindCandidateProfileUseCase(auth),
    saveUserRole: SaveUserRoleUseCase(auth),
    createCandidateProfile: CreateCandidateProfileUseCase(auth),
    getCandidateProfile: GetCandidateProfileUseCase(auth),
    getRecruiterProfile: GetRecruiterProfileUseCase(auth),
    registerRecruiter: RegisterRecruiterUseCase(auth),
    updateCandidateProfile: UpdateCandidateProfileUseCase(auth),
    updateCandidatePreferences: UpdateCandidatePreferencesUseCase(auth),
    updateRecruiterProfile: UpdateRecruiterProfileUseCase(auth),
  );
}

DocumentsAgentProvider buildDocumentsAgentProvider({
  CareerAgentRemoteDataSource? repository,
}) {
  final careerAgent = CareerAgentRepositoryImpl(
    repository ?? CareerAgentRemoteDataSourceImpl(),
  );
  return DocumentsAgentProvider(
    getBaseResume: GetBaseResumeUseCase(careerAgent),
    saveBaseResume: SaveBaseResumeUseCase(careerAgent),
    extractResumeText: ExtractResumeTextUseCase(careerAgent),
    tailorDocuments: TailorDocumentsUseCase(careerAgent),
    saveTailoredDocuments: SaveTailoredDocumentsUseCase(careerAgent),
    logAtsAction: LogAtsActionUseCase(careerAgent),
  );
}

FormAgentProvider buildFormAgentProvider({
  CareerAgentRemoteDataSource? repository,
}) {
  final careerAgent = CareerAgentRepositoryImpl(
    repository ?? CareerAgentRemoteDataSourceImpl(),
  );
  return FormAgentProvider(
    getFrequentAnswers: GetFrequentAnswersUseCase(careerAgent),
    saveFrequentAnswer: SaveFrequentAnswerUseCase(careerAgent),
    deleteFrequentAnswer: DeleteFrequentAnswerUseCase(careerAgent),
    draftFormAnswers: DraftFormAnswersUseCase(careerAgent),
    logAtsAction: LogAtsActionUseCase(careerAgent),
    getAtsLog: GetAtsLogUseCase(careerAgent),
  );
}

DeckFiltersProvider buildDeckFiltersProvider({
  DeckFiltersRemoteDataSource? repository,
}) {
  final deckFilters = DeckFiltersRepositoryImpl(
    repository ?? DeckFiltersRemoteDataSourceImpl(),
  );
  return DeckFiltersProvider(
    getBlockedCompanies: GetBlockedCompaniesUseCase(deckFilters),
    getStrictSalaryFilter: GetStrictSalaryFilterUseCase(deckFilters),
    blockCompany: BlockCompanyUseCase(deckFilters),
    unblockCompany: UnblockCompanyUseCase(deckFilters),
    updateStrictSalaryFilter: UpdateStrictSalaryFilterUseCase(deckFilters),
  );
}

VerificationCodesProvider buildVerificationCodesProvider({
  GmailRemoteDataSource? repository,
}) {
  final gmail = GmailRepositoryImpl(repository ?? GmailRemoteDataSourceImpl());
  return VerificationCodesProvider(
    getRecentVerificationCodes: GetRecentVerificationCodesUseCase(gmail),
  );
}

InterviewsProvider buildInterviewsProvider({
  InterviewsRemoteDataSource? repository,
  DateTime Function()? nowProvider,
}) {
  final interviews = InterviewsRepositoryImpl(
    repository ?? InterviewsRemoteDataSourceImpl(),
  );
  return InterviewsProvider(
    getUserInterviews: GetUserInterviewsUseCase(interviews),
    scheduleInterview: ScheduleInterviewUseCase(interviews),
    rescheduleInterview: RescheduleInterviewUseCase(interviews),
    cancelInterview: CancelInterviewUseCase(interviews),
    markInterviewCompleted: MarkInterviewCompletedUseCase(interviews),
    saveCandidateInterviewNote: SaveCandidateInterviewNoteUseCase(interviews),
    nowProvider: nowProvider,
  );
}

NotificationsProvider buildNotificationsProvider({
  NotificationsRemoteDataSource? repository,
  PushRepository? push,
}) {
  final notifications = NotificationsRepositoryImpl(
    repository ?? NotificationsRemoteDataSourceImpl(),
  );
  return NotificationsProvider(
    watchIncomingNotifications: WatchIncomingNotificationsUseCase(
      notifications,
    ),
    getNotifications: GetNotificationsUseCase(notifications),
    markNotificationAsRead: MarkNotificationAsReadUseCase(notifications),
    markAllNotificationsAsRead: MarkAllNotificationsAsReadUseCase(
      notifications,
    ),
    registerPushDevice: RegisterPushDeviceUseCase(push ?? buildFakePush()),
  );
}

SwipesProvider buildSwipesProvider({
  VacanciesRemoteDataSource? vacanciesRepository,
  SwipesRemoteDataSource? swipesRepository,
}) {
  final vacancies = VacanciesRepositoryImpl(
    vacanciesRepository ?? VacanciesRemoteDataSourceImpl(),
  );
  final swipes = SwipesRepositoryImpl(
    swipesRepository ?? SwipesRemoteDataSourceImpl(),
  );
  return SwipesProvider(
    getActiveVacancies: GetActiveVacanciesUseCase(vacancies),
    getCandidateSwipes: GetCandidateSwipesUseCase(swipes),
    registerSwipe: RegisterSwipeUseCase(swipes),
    deleteSwipe: DeleteSwipeUseCase(swipes),
  );
}

VacanciesProvider buildVacanciesProvider({
  VacanciesRemoteDataSource? repository,
}) {
  final vacancies = VacanciesRepositoryImpl(
    repository ?? VacanciesRemoteDataSourceImpl(),
  );
  return VacanciesProvider(
    getTechnologyCatalog: GetTechnologyCatalogUseCase(vacancies),
    getCompanyVacancies: GetCompanyVacanciesUseCase(vacancies),
    createVacancy: CreateVacancyUseCase(vacancies),
    updateVacancy: UpdateVacancyUseCase(vacancies),
    changeVacancyStatus: ChangeVacancyStatusUseCase(vacancies),
  );
}

FormAutomationProvider buildFormAutomationProvider({
  required FormAutomationRemoteDataSource automation,
  required CareerAgentRemoteDataSource careerAgent,
}) {
  final forms = FormAutomationRepositoryImpl(automation);
  final agent = CareerAgentRepositoryImpl(careerAgent);
  return FormAutomationProvider(
    readExternalForm: ReadExternalFormUseCase(forms),
    fillExternalForm: FillExternalFormUseCase(forms),
    logAtsAction: LogAtsActionUseCase(agent),
  );
}

/// Push repository backed by fakes: no token unless one is given.
PushRepository buildFakePush({
  FakePushMessagingDataSource? messaging,
  FakePushTokenRemoteDataSource? remote,
}) {
  return PushRepositoryImpl(
    messaging ?? FakePushMessagingDataSource(),
    remote ?? FakePushTokenRemoteDataSource(),
  );
}
