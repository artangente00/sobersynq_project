abstract class AppRoutes {
  // ───────────── Auth / Boot ─────────────
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String auth = '/auth';
  static const String signIn = '/sign-in';
  static const String createAccount = '/create-account';

  // ───────────── Core App ─────────────
  static const String home = '/home';
  static const String profile = '/profile';
  static const String userProfile = '/user-profile'; // ✅ added
  static const String editProfile = '/edit-profile';

  // ───────────── Sobriety / Recovery ─────────────
  static const String countdown = '/countdown';
  static const String steps = '/steps';
  static const String stepsDetail = '/steps_detail';
  static const String twelveStepAlchemy = '/twelve-step-alchemy';
  static const String milestoneVault = '/milestone-vault';
  static const String recoveryLineage = '/recovery-lineage';
  static const String nightlyReflection = '/nightly-reflection';

  // ───────────── Wellness / Growth ─────────────
  static const String oracle = '/oracle';
  static const String gratitude = '/gratitude';
  static const String frequency = '/frequency';
  static const String memory = '/memory';
  static const String angelNumber = '/angel-number';
  static const String emergency = '/emergency';

  // ───────────── Chat / Social ─────────────
  static const String directMessage = '/direct-message'; // ✅ added
  static const String dmInbox = '/dm-inbox'; // ✅ added
  static const String soberMatch = '/sober-match';

  // ───────────── Sober Signal / Events ─────────────
  static const String soberSignal = '/sober-signal';
  static const String soberEvents = '/sober-events';
  static const String eventsPortal = '/events-portal';
}
