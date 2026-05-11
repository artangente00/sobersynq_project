import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/widgets/main_app_widget.dart';
import '../features/relapse_report/presentation/pages/relapse_report_screen.dart';
import '../features/celion_chat/presentation/pages/celion_chat_screen.dart';
import '../features/voice_mode/presentation/pages/voice_mode_screen.dart';
import '../features/auth/presentation/pages/auth_page.dart';
import '../features/auth/presentation/pages/create_account_page.dart';
import '../features/auth/presentation/pages/onboarding_page.dart';
import '../features/auth/presentation/pages/sign_in_page.dart';
import '../features/auth/presentation/pages/splash_page.dart';
import '../features/chat/presentation/pages/chat_page.dart';
import '../features/chat/presentation/pages/dm_inbox_page.dart';
import '../features/countdown/presentation/pages/countdown_page.dart';
import '../features/emergency/presentation/pages/emergency_page.dart';
import '../features/frequency/presentation/pages/frequency_page.dart';
import '../features/memory/presentation/pages/memory_page.dart';
import '../features/milestone_vault/presentation/pages/milestone_vault_page.dart';
import '../features/nightly_reflection/presentation/pages/nightly_reflection_page.dart';
import '../features/profile/presentation/pages/edit_profile_page.dart';
import '../features/profile/presentation/pages/profile_page.dart';
import '../features/profile/presentation/pages/all_features_page.dart';
import '../features/profile/presentation/pages/privacy_settings_page.dart';
import '../features/profile/presentation/pages/friend_requests_page.dart';
import '../features/profile/presentation/pages/public_profile_page.dart';
import '../features/recovery_lineage/presentation/pages/recovery_lineage_page.dart';
import '../features/steps/presentation/pages/steps_page.dart';
import '../features/steps_detail/presentation/pages/steps_detail_page.dart';
import '../features/twelve_step_alchemy/presentation/pages/twelve_step_alchemy_page.dart';
import '../features/dating_hub/dating_hub_entry_page.dart';
import 'package:sober_synq/features/sober_events/presentation/pages/events_portal_page.dart';
import 'package:sober_synq/features/sober_signal/presentation/pages/sober_events_page.dart';
import 'package:sober_synq/features/sober_signal/presentation/pages/sober_signal_page.dart';
import 'package:sober_synq/features/meditation/presentation/pages/daily_meditation_page.dart';
import 'package:sober_synq/features/daily_challenges_microhabits/presentation/pages/daily_challenges_screen.dart';
import 'package:sober_synq/features/10steps_evening_reflection/presentation/pages/evening_reflection_page.dart';
import 'package:sober_synq/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:sober_synq/features/10steps_evening_reflection/presentation/pages/reflection_summary_page.dart';
import 'package:sober_synq/features/gratitude/presentation/pages/gratitude_page.dart';
import 'package:sober_synq/features/oracle/presentation/pages/oracle_page.dart';
import 'package:sober_synq/features/oracle/presentation/pages/sponsor_assessment_page.dart';
import 'package:sober_synq/features/scholarship/presentation/pages/scholarship_home_screen.dart';
import 'package:sober_synq/features/scholarship/presentation/pages/scholarship_success_screen.dart';
import 'package:sober_synq/features/scholarship/presentation/pages/scholarship_verification_screen.dart';
import 'package:sober_synq/features/scholarship/presentation/pages/scholarship_video_player_screen.dart';
import 'package:sober_synq/features/adopt/screens/adopt_home_screen.dart';
// ✅ ADD: Safeguard + Work Exchange imports
import '../features/safeguard/presentation/pages/safeguard_page.dart';
import '../features/angel_number/presentation/pages/angel_number_page.dart';
import '../sober_work_exchange/pages/job_feed_page.dart';
// Phase 3: Wearables
import '../features/wearables/presentation/pages/wearables_screen.dart';
import '../features/wearables/presentation/pages/signal_dashboard_screen.dart';
import '../features/wearables/presentation/pages/wearables_onboarding_page.dart';
import '../features/wearables/presentation/pages/device_management_screen.dart';
import '../sober_work_exchange/providers/work_exchange_provider.dart';
import 'package:sober_synq/features/legal/terms_of_service_page.dart';
import 'package:sober_synq/features/legal/eula_page.dart';
import 'package:sober_synq/features/auth/presentation/pages/privacy_policy_page.dart';
import 'package:sober_synq/features/twelve_step_alchemy/presentation/pages/step_reflection_page.dart';
import 'package:sober_synq/features/reading_hub/presentation/pages/reading_hub_page.dart';

// Security / MFA
import '../features/auth/presentation/pages/mfa_enrollment_page.dart';
import '../features/auth/presentation/pages/mfa_challenge_page.dart';

// ✅ NEW: Import subscription components
import '../features/subscription/screens/paywall_screen.dart';
import '../features/subscription/services/iap_service.dart';
import '../features/subscription/services/subscription_manager.dart';

import 'package:provider/provider.dart';

import 'app_routes.dart';

class _WearablesAccessMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    if (!Get.isRegistered<SubscriptionManager>()) return null;
    final mgr = Get.find<SubscriptionManager>();
    if (!mgr.hasFeature('wearables')) {
      return RouteSettings(name: AppRoutes.paywall, arguments: {'initialCard': 2});
    }
    return null;
  }
}

class AppPages {
  static final pages = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashPage(),
      transition: Transition.fade,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.auth,
      page: () => const AuthPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.signIn,
      page: () => const SignInPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.createAccount,
      page: () => const CreateAccountPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const MainAppWidget(),
      transition: Transition.fade,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.readingHub,
      page: () => const ReadingHubPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfilePage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.userProfile,
      page: () => const PublicProfilePage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
    ),
    GetPage(
      name: AppRoutes.steps,
      page: () => const StepsPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.frequency,
      page: () => const FrequencyPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.memory,
      page: () => const MemoryPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.angelNumber,
      page: () => const AngelNumberPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.emergency,
      page: () => const EmergencyPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.stepsDetail,
      page: () => const StepsDetailPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.editProfile,
      page: () => const EditProfilePage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.friendRequests,
      page: () => const FriendRequestsPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.privacySettings,
      page: () => const PrivacySettingsPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.directMessage,
      page: () => const ChatPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
    ),
    GetPage(
      name: AppRoutes.dmInbox,
      page: () => const DmInboxPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
    ),
    GetPage(
      name: AppRoutes.milestoneVault,
      page: () => const MilestoneVaultPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.recoveryLineage,
      page: () => const RecoveryLineagePage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.soberSignal,
      page: () => const SoberSignalPage(),
      transition: Transition.upToDown,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.twelveStepAlchemy,
      page: () => const TwelveStepAlchemyPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.nightlyReflection,
      page: () => const NightlyReflectionPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.countdown,
      page: () => const CountdownPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.soberMatch,
      page: () => const DatingHubEntryPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.soberEvents,
      page: () => const SoberEventsPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.eventsPortal,
      page: () => const EventsPortalPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.dailyMeditation,
      page: () => const DailyMeditationPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.dailyChallenges,
      page: () => const DailyChallengesScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.eveningReflection,
      page: () => const EveningReflectionPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.forgotPassword,
      page: () => const ForgotPasswordPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.reflectionSummary,
      page: () => const ReflectionSummaryPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.gratitude,
      page: () => const GratitudePage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.termsOfService,
      page: () => const TermsOfServicePage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.eula,
      page: () => const EulaPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.privacyPolicy,
      page: () => const PrivacyPolicyPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.oracle,
      page: () => const OraclePage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.sponsorAssessment,
      page: () => const SponsorAssessmentPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.workExchange,
      page: () => ChangeNotifierProvider(
        create: (_) => WorkExchangeProvider(),
        child: const JobFeedPage(),
      ),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.adopt,
      page: () => const AdoptHomeScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    // ✅ ADD: Safeguard route
    GetPage(
      name: AppRoutes.safeguard,
      page: () => const SafeGuardPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    // ✅ NEW: Paywall route
    GetPage(
      name: AppRoutes.paywall,
      page: () {
        final args = Get.arguments;
        final initialCard = (args is Map && args['initialCard'] is int)
            ? args['initialCard'] as int
            : 1;
        return PaywallScreen(
          iapService: Get.find<IAPService>(),
          subscriptionManager: Get.find<SubscriptionManager>(),
          initialCard: initialCard,
        );
      },
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    // Scholarship
    GetPage(
      name: AppRoutes.scholarshipHome,
      page: () => const ScholarshipHomeScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.scholarshipVideoPlayer,
      page: () => const ScholarshipVideoPlayerScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.scholarshipVerification,
      page: () => const ScholarshipVerificationScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.scholarshipSuccess,
      page: () => const ScholarshipSuccessScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.stepReflection,
      page: () => const StepReflectionPage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    GetPage(
      name: AppRoutes.allFeatures,
      page: () => const AllFeaturesPage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    // Celion Chat
    GetPage(
      name: AppRoutes.celionChat,
      page: () => const CelionChatScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    // Voice Mode
    GetPage(
      name: AppRoutes.voiceMode,
      page: () => const VoiceModeScreen(),
      transition: Transition.downToUp,
      transitionDuration: const Duration(milliseconds: 350),
    ),

    // Phase 4: Relapse Report
    GetPage(
      name: AppRoutes.relapseReport,
      page: () => const RelapseReportScreen(),
      transition: Transition.upToDown,
      transitionDuration: const Duration(milliseconds: 350),
    ),

    // Phase 3: Wearables
    GetPage(
      name: AppRoutes.wearables,
      page: () => const WearablesScreen(),
      middlewares: [_WearablesAccessMiddleware()],
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.signals,
      page: () => const SignalDashboardScreen(),
      middlewares: [_WearablesAccessMiddleware()],
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.wearablesOnboarding,
      page: () => const WearablesOnboardingPage(),
      transition: Transition.fade,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: AppRoutes.wearablesManage,
      page: () => const DeviceManagementScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),

    // Security / MFA
    GetPage(
      name: AppRoutes.mfaEnrollment,
      page: () => const MfaEnrollmentPage(),
      transition: Transition.downToUp,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.mfaChallenge,
      page: () => const MfaChallengePage(),
      transition: Transition.downToUp,
      transitionDuration: const Duration(milliseconds: 300),
    ),
  ];
}
