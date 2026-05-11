# Scholarship Feature (Rebuilt In-Repo)

This repo now includes a full Scholarship feature:

- Flutter UI + service layer under `lib/features/scholarship/`
- Cloud Functions callables + scheduled tasks in `functions/index.js`
- Firestore rules + indexes updates (`firestore.rules`, `firestore.indexes.json`)
- Storage rules (`storage.rules`) wired in `firebase.json`

## Firestore data you must seed

Create documents in:

`scholarship_videos/{videoId}`

Recommended fields:

```json
{
  "active": true,
  "title": "Sponsor Video Title",
  "description": "Short description shown in-app",
  "videoUrl": "https://... (direct HTTPS playback URL) OR gs://bucket/path OR a Storage path like scholarship_videos/foo.mp4",
  "thumbnailUrl": "https://... (optional)",
  "durationSeconds": 60,
  "advertiserId": "acme",
  "questions": [
    {
      "id": "q1",
      "prompt": "Question text?",
      "options": ["A", "B", "C", "D"],
      "correctIndex": 1
    }
  ]
}
```

Notes:
- If you use a Firebase Storage URL/path for `videoUrl`, the app resolves it to a playable download URL at runtime.
- `correctIndex` is never returned to the client; it is used server-side for grading.
- Reward mapping is server-side, based on `durationSeconds`:
  - `<= 30s` → 3 hours
  - `<= 60s` → 8 hours
  - `<= 120s` → 24 hours

## Cloud Functions

Callable functions used by the app:
- `scholarshipGetHome`
- `scholarshipStartVideo`
- `scholarshipMarkWatchedComplete`
- `scholarshipSubmitVerification`

Scheduled tasks:
- `scholarshipExpireCreditsDaily` (marks expired credits inactive)
- `scholarshipCleanupDailyDocs` (prunes old daily docs)

## App Check (important)

If App Check enforcement is enabled in Firebase Console, the app must have an App Check provider activated.
This repo activates App Check on app startup in `lib/main.dart`.

- Debug builds use `AndroidProvider.debug` / `AppleProvider.debug`.
  - Grab the debug token from Logcat and add it in Firebase Console → App Check → Debug tokens.
- If you are testing a profile/release build locally and your device/emulator can't pass Play Integrity/App Attest yet, run with `--dart-define=APP_CHECK_DEBUG=true` so the debug provider is used.
- Release builds use `AndroidProvider.playIntegrity` / `AppleProvider.appAttest`.

## App entry point

From the main Home screen, there is a new card:
- **Scholarship Credits** → routes to `AppRoutes.scholarshipHome`

Routes:
- `AppRoutes.scholarshipHome`
- `AppRoutes.scholarshipVideoPlayer`
- `AppRoutes.scholarshipVerification`
- `AppRoutes.scholarshipSuccess`
