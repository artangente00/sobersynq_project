class AppConstants {
  // App Information
  static const String appName = 'SOBER SYNQ';
  static const String appTagline = 'A gentle space for clarity and strength';
  static const String appVersion = 'Version 1.0.3';
  
  // Routes
  static const String splashRoute = '/splash';
  static const String onboardingRoute = '/onboarding';
  static const String authRoute = '/auth';
  static const String signInRoute = '/sign-in';
  static const String createAccountRoute = '/create-account';
  static const String homeRoute = '/home';
  
  // Animation Durations
  static const Duration splashDuration = Duration(seconds: 3);
  static const Duration pageTransitionDuration = Duration(milliseconds: 300);
  
  // Storage Keys
  static const String isFirstTimeKey = 'is_first_time';
  static const String isLoggedInKey = 'is_logged_in';
  static const String userEmailKey = 'user_email';
  static const String rememberMeKey = 'remember_me';
  
  // Validation Messages
  static const String emailRequired = 'Email is required';
  static const String emailInvalid = 'Please enter a valid email';
  static const String passwordRequired = 'Password is required';
  static const String passwordMinLength = 'Password must be at least 8 characters';
  static const String passwordMismatch = 'Passwords do not match';
  static const String nameRequired = 'Full name is required';
  static const String termsRequired = 'Please accept the terms and conditions';
} 