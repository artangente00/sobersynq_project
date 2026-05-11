# SOBER SYNQ - Flutter Authentication Flow

A beautiful and modern authentication flow for the SOBER SYNQ app, built with Flutter and GetX.

## Features

### 🎨 Design
- **Dark Theme**: Elegant dark purple and black color scheme
- **Modern UI**: Clean, minimalist design with rounded corners and smooth animations
- **Responsive**: Adapts to different screen sizes
- **Accessible**: Proper contrast ratios and touch targets

### 🔐 Authentication Flow
1. **Splash Screen**: App logo, name, tagline, and loading animation
2. **Onboarding**: Welcome message with progress indicators
3. **Authentication**: Tabbed interface for Sign In and Create Account
4. **Form Validation**: Real-time validation with user-friendly error messages
5. **Password Visibility**: Toggle password visibility for better UX
6. **Remember Me**: Option to remember user credentials
7. **Terms & Conditions**: Required acceptance for account creation

### 🛠 Technical Features
- **GetX State Management**: Reactive state management with observables
- **Route Management**: Named routes with smooth transitions
- **Form Validation**: Comprehensive validation with error handling
- **Local Storage**: SharedPreferences for persistent data
- **Clean Architecture**: Organized code structure following best practices
- **Speech-to-Text**: Voice input for gratitude posts and Oracle chat
- **Firebase Integration**: Authentication and Firestore database
- **OpenAI Integration**: AI-powered Oracle chat responses

## Project Structure

```
lib/
├── core/
│   ├── constants/
│   │   └── app_constants.dart
│   ├── theme/
│   │   └── app_theme.dart
│   └── widgets/
├── features/
│   └── auth/
│       └── presentation/
│           ├── controllers/
│           │   └── auth_controller.dart
│           ├── pages/
│           │   ├── splash_page.dart
│           │   ├── onboarding_page.dart
│           │   ├── auth_page.dart
│           │   ├── sign_in_page.dart
│           │   ├── create_account_page.dart
│           │   └── home_page.dart
│           └── widgets/
└── routes/
    ├── app_pages.dart
    └── app_routes.dart
```

## Getting Started

### Prerequisites
- Flutter SDK (3.x or higher)
- Dart SDK
- Android Studio / VS Code

### Installation

1. Clone the repository
2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

## Dependencies

- **get**: ^4.6.6 - State management and navigation
- **form_validator**: ^2.1.1 - Form validation
- **shared_preferences**: ^2.2.2 - Local storage
- **speech_to_text**: ^6.6.0 - Speech recognition
- **firebase_core**: ^3.6.0 - Firebase core functionality
- **firebase_auth**: ^5.3.3 - Firebase authentication
- **cloud_firestore**: ^5.4.3 - Firestore database
- **dio**: ^5.4.3+1 - HTTP client for API calls

## Usage

### Authentication Flow

1. **Splash Screen**: App initializes and checks user status
2. **Onboarding**: First-time users see welcome screen
3. **Sign In**: Existing users can sign in with email/password
4. **Create Account**: New users can create an account
5. **Home**: Successfully authenticated users see the main app

### Features

- **Email Validation**: Real-time email format validation
- **Password Requirements**: Minimum 8 characters
- **Password Confirmation**: Must match for account creation
- **Remember Me**: Saves login credentials locally
- **Terms Acceptance**: Required for account creation
- **Error Handling**: User-friendly error messages
- **Loading States**: Visual feedback during authentication
- **Speech-to-Text**: Voice input for gratitude posts and Oracle chat
- **AI Chat**: OpenAI-powered Oracle responses
- **Gratitude Posts**: Share and like gratitude messages
- **Sobriety Tracking**: Countdown timer for recovery journey

## Customization

### Colors
Edit `lib/core/theme/app_theme.dart` to customize:
- Primary colors
- Background colors
- Text colors
- Button styles

### Text
Edit `lib/core/constants/app_constants.dart` to customize:
- App name and tagline
- Validation messages
- Route names

### Animations
Customize animations in individual pages:
- Splash screen animations
- Page transitions
- Loading indicators

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For support and questions, please open an issue in the repository.
