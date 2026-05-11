# SSO Setup Checklist

This project now includes app-side SSO handlers for Google, Facebook, and Apple.
To make them succeed on real devices, complete provider configuration in Firebase and platform consoles.

## 1) Firebase Authentication

1. Open Firebase Console -> Authentication -> Sign-in method.
2. Enable providers:
   - Google
   - Facebook
   - Apple
3. Save changes.

## 2) Google Sign-In (Android/iOS)

1. In Firebase Project Settings -> Android app `com.sober.synq`, add SHA-1 and SHA-256.
2. Download a fresh `android/app/google-services.json`.
3. Replace the existing file.
4. Verify `oauth_client` is present in the new JSON (current file has empty arrays, which blocks Google login).
5. For iOS, download a fresh `ios/Runner/GoogleService-Info.plist` that includes `CLIENT_ID` and `REVERSED_CLIENT_ID`.

## 3) Facebook Login

1. Create/configure Facebook app in Meta for Developers.
2. In Firebase Authentication -> Sign-in method -> Facebook:
   - enable provider
   - set Facebook App ID + App Secret from Meta
3. Replace placeholders in app files with real values:
   - `FACEBOOK_APP_ID`
   - `FACEBOOK_CLIENT_TOKEN`
4. Files already prepared with placeholders:
   - `android/app/src/main/res/values/strings.xml`
   - `android/app/src/main/AndroidManifest.xml`
   - `ios/Runner/Info.plist`
5. In Meta -> Facebook Login -> Settings, add Firebase redirect URI:
   - `https://sober-synq.firebaseapp.com/__/auth/handler`

## 4) Sign in with Apple

1. In Apple Developer portal, enable Sign in with Apple for the app identifier.
2. In Xcode Runner target, ensure Sign in with Apple capability is enabled.
3. `ios/Runner/Runner.entitlements` already includes:
   - `com.apple.developer.applesignin = Default`

## 5) Rebuild

After updating Firebase/provider files:

```bash
flutter clean
flutter pub get
flutter run
```
