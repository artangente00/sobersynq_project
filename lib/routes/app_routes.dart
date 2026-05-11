abstract class AppRoutes {
  // ───────────── Auth / Boot ─────────────

  static const String splash = '/splash';

  static const String onboarding = '/onboarding';

  static const String auth = '/auth';

  static const String signIn = '/sign-in';

  static const String createAccount = '/create-account';

  // ───────────── Core App ─────────────

  static const String home = '/home';

  static const String blog = '/blog';

  static const String readingHub = '/reading-hub';

  static const String readings = '/reading-hub'; // Alias for readingHub

  static const String profile = '/profile';

  static const String userProfile = '/user-profile';

  static const String editProfile = '/edit-profile';

  static const String dailyMeditation = '/daily-meditation';

  static const String dailyChallenges = '/daily-challenges';

  static const String eveningReflection = '/evening-reflection';

  static const String reflectionSummary = '/reflection-summary';

  static const String termsOfService = '/terms-of-service';

  static const String eula = '/eula';

  static const String privacyPolicy = '/privacy-policy';

  // ───────────── Subscription ─────────────

  // ✅ NEW: Paywall route

  static const String paywall = '/paywall';

  // ───────────── Sobriety / Recovery ─────────────

  static const String countdown = '/countdown';

  static const String steps = '/steps';

  static const String stepsDetail = '/steps_detail';

  static const String twelveStepAlchemy = '/twelve-step-alchemy';

  static const String milestoneVault = '/milestone-vault';

  static const String recoveryLineage = '/recovery-lineage';

  static const String nightlyReflection = '/nightly-reflection';

  static const String stepReflection = '/twelve-step-alchemy/reflection';

  // ───────────── Wellness / Growth ─────────────

  static const String oracle = '/oracle';

  static const String sponsorAssessment = '/sponsor-assessment';

  static const String gratitude = '/gratitude';

  static const String frequency = '/frequency';

  static const String memory = '/memory';
  static const String angelNumber = '/angel-number';

  static const String emergency = '/emergency';

  // ───────────── Chat / Social ─────────────

  static const String celionChat = '/celion-chat';

  static const String voiceMode = '/voice-mode';

  static const String directMessage = '/direct-message';

  static const String dmInbox = '/dm-inbox';

  static const String soberMatch = '/sober-match';

  static const String privacySettings = '/privacy-settings';

  static const String friendRequests = '/friend-requests';

  // ───────────── Sober Signal / Events ─────────────

  static const String soberSignal = '/sober-signal';

  static const String soberEvents = '/sober-events';

  static const String eventsPortal = '/events-portal';

  static const String forgotPassword = '/forgot-password';

  static const String safeguard = '/safeguard';

  static const String workExchange = '/work-exchange';

  static const String adopt = '/adopt';

  // Scholarship

  static const String scholarshipHome = '/scholarship';

  static const String scholarshipVideoPlayer = '/scholarship/video';

  static const String scholarshipVerification = '/scholarship/verification';

  static const String scholarshipSuccess = '/scholarship/success';

  static const String allFeatures = '/all-features';

  // ───────────── Phase 4: Intelligence ─────────────
  static const String relapseReport = '/report-relapse';

  // ───────────── Phase 3: Wearables ─────────────
  static const String wearables           = '/wearables';
  static const String signals             = '/signals';
  static const String wearablesOnboarding = '/wearables/onboarding';
  static const String wearablesManage     = '/wearables/manage';

  // ───────────── Security / MFA ─────────────
  static const String mfaEnrollment = '/mfa-enrollment';
  static const String mfaChallenge  = '/mfa-challenge';
}
