# Wearables Feature — Overview

## What the Wearables Feature Does

The wearables feature is SoberSynq's **pre-relapse early warning system**. It connects your fitness tracker (Apple Watch, Fitbit, or Oura Ring) to Celion so the AI can detect physiological stress patterns — like poor sleep, low HRV, or elevated resting heart rate — before you're consciously aware of them.

It is not a step counter or fitness tracker. It watches for the body signals that historically precede relapse, and uses them to:
- Proactively send Celion check-in notifications when risk is elevated
- Personalize Celion's responses in both chat and voice sessions with your current biometric state

---

## Feature List

| Feature | Description |
|---------|-------------|
| **Device onboarding wizard** | 4-step flow guiding first-time connection of Apple Watch, Fitbit, or Oura Ring |
| **HealthKit integration** | Reads heart rate, HRV, sleep, steps, SpO₂ from Apple Health on iOS |
| **Fitbit OAuth** | Connects to Fitbit API for heart rate, sleep, stress score, skin temperature |
| **Oura Ring OAuth** | Connects to Oura API for readiness score, HRV, sleep score, SpO₂, body temp |
| **Baseline learning** | Builds a personal baseline per signal type over a rolling 14-day window (min 5 readings) |
| **Anomaly detection** | Flags deviations > 1 SD from personal baseline as Mild / Moderate / Significant |
| **Pre-relapse risk score** | 0–10 score computed from weighted anomalies + convergence multipliers |
| **Signal dashboard** | Visualises risk score, 7-day trend chart, and recent anomaly events |
| **Background sync** | 6-hour periodic sync via BGTaskScheduler (iOS) / WorkManager (Android) |
| **Push notifications** | Celion check-in notification when risk score ≥ 6.0 (opens Celion Chat on tap) |
| **Device management** | Disconnect, replace, or add devices after initial setup; manual sync button |
| **Celion context injection** | Risk score + recent anomalies are injected into Celion's system prompt for every chat and voice session |

---

## UI Screens

| Screen | Route | File | When shown |
|--------|-------|------|------------|
| **Wearables Home** | `/wearables` | `wearables_screen.dart` | Entry point; shows connected devices, risk score banner, and nav buttons |
| **Onboarding Wizard** | `/wearables/onboarding` | `wearables_onboarding_page.dart` | First visit when no device is connected and onboarding not yet completed |
| **Signal Dashboard** | `/signals` | `signal_dashboard_screen.dart` | Risk score card, 7-day trend chart, anomaly signal tiles |
| **Device Management** | `/wearables/manage` | `device_management_screen.dart` | Disconnect / replace / add devices; manual sync |

### Wearables Home (`/wearables`)
- Risk score banner (color-coded teal / amber / red) with "Details" link to Signal Dashboard
- Device cards for Apple Watch, Fitbit, and Oura Ring showing connection status
- "Connect" button per device (disabled with warning if API keys not injected for Fitbit/Oura)
- "View My Signals" button → Signal Dashboard (only visible when any device is connected)
- "Manage Devices" button → Device Management (only visible when any device is connected)
- Sync status text below buttons

### Onboarding Wizard (`/wearables/onboarding`)
4-step PageView:
1. **Welcome** — teal hero illustration, feature pill summary, "Get Started" CTA
2. **Choose Device** — animated multi-select cards (Apple Watch, Fitbit, Oura Ring)
3. **Connect** — per-device connect cards; "Skip remaining devices" option
4. **All Set** — success state, connected device names, "Go to Dashboard" CTA

Back button is intercepted (no accidental exit mid-flow).

### Signal Dashboard (`/signals`)
- Risk score card with color (teal = 0–3.4, amber = 3.5–5.9, red = 6.0–10)
- 7-day line chart of pre-relapse risk scores
- Signal event tiles listing recent anomalies with type, severity, and timestamp
- Empty state with "No signals yet — Celion is still learning your baseline" message

### Device Management (`/wearables/manage`)
- **Connected devices** section: each device shows active signal types, last sync time, "Disconnect" and "Replace" buttons
- Disconnect sheet: warning about pausing signal tracking + baseline preservation info
- Replace sheet: lists unconnected devices to switch to
- Apple Watch note: HealthKit cannot be disconnected from within the app (iOS Settings required)
- **Available devices** section: quick connect for any unconnected device

---

## How Wearables Influence Celion's Responses

When a user opens a chat or voice session with Celion, the wearables pipeline injects a **BIOMETRIC CONTEXT** block into Celion's system prompt automatically:

```
BIOMETRIC CONTEXT (from connected wearables — use to personalize your response):
- Pre-relapse risk score: 7.2/10 (ELEVATED)
- Recent anomalies: HRV (significant, ~14h ago); Sleep Score (moderate, ~14h ago)
- Factor this physiological data into your response. The user may not be aware of these patterns.
```

This means Celion can:
- Proactively reference that the user has had poor sleep or low HRV recently
- Adjust its tone and urgency based on the current risk level
- Connect biometric patterns to what the user is saying (e.g., "You mentioned feeling anxious — your HRV has also been low the past two days, which often compounds that feeling")

Context is injected in:
- **Chat sessions** — via `_getOracleResponse()` in `oracle_controller.dart`
- **Voice sessions** — via `_buildRealtimeSessionPrompt()` in `oracle_controller.dart`

If no wearables are connected or the risk score is zero, the block is omitted silently — Celion behaves as normal.

---

# Wearables Testing Walkthrough
## For Developers AND Beta Testers
PART 1 — BETA TESTER GUIDE
What an end user needs to do to test the wearables feature

What is this feature?
The wearables feature connects your fitness tracker to SoberSynq. Over time, Celion learns what "normal" looks like for your body. When your biometrics shift — poor sleep, elevated heart rate, low HRV — Celion detects it early and sends you a check-in before you reach a breaking point.

It is not a step counter. It is a pre-relapse early warning system.

What you need before you start
Option A — Apple Watch (easiest to test)
An iPhone with an Apple Watch paired, or
An iPhone with health data in the Health app (from any source — Garmin, manual entries, etc.)
No accounts to create, no API keys needed
Option B — Fitbit
A Fitbit device and a Fitbit account
The beta tester does NOT handle API keys — the developer must build the app with keys injected (see Part 2)
Option C — Oura Ring
An Oura Ring device and an Oura account
Same as Fitbit — keys are handled by the developer at build time
Where to find the wearables feature in the app
Important: Wearables is not in the main bottom navigation bar. You reach it through:

Open the app and sign in
Tap the Home tab
Look for a "Connect Wearables" entry point — or navigate directly through the menu/profile area
The route is /wearables — on first visit, you will be taken straight into the onboarding wizard
If you've already connected a device before, the home/wearables screen will show a risk score banner and buttons for "View My Signals" and "Manage Devices" instead.

Step-by-step: First time setup (Onboarding Wizard)
Screen 1 — Welcome
Read the intro explaining how Celion monitors your biometrics
Tap Get Started
Screen 2 — Choose Your Device
Select which device(s) you want to connect
You can select more than one (e.g. Apple Watch + Oura)
Tap Continue
Screen 3 — Connect
Tap Connect next to each device you selected:

Apple Watch / HealthKit:

Your iPhone shows a system permission sheet listing health data types
Tap Turn On All (or approve each one individually)
That's it — no browser, no account login needed
Fitbit:

Tapping Connect opens a browser window
Log in to your Fitbit account
Tap Allow to grant SoberSynq access
The browser closes and you're returned to the app automatically
Oura Ring:

Same as Fitbit — browser opens, log in, tap Allow, return to app
Screen 4 — All Set
Shows which devices connected successfully
Tap Go to Dashboard to see your signals
What you'll see on the Signal Dashboard (/signals)
In the first 1–4 days
The dashboard will show "No signals yet" — this is normal. Celion needs at least 5 readings per signal type to build your personal baseline before it can detect anything unusual.

Think of it like this: Celion can't know your heart rate is "high" until it knows what your normal heart rate looks like.

After ~5 days of data
You'll start seeing:

A risk score card at the top (0–10 scale, color-coded)
A 7-day trend chart showing your pre-relapse risk over time
A signals list showing any anomalies detected (deviations from your baseline)
Risk score colors
Color	Score	Meaning
🟢 Teal	0–3.4	All Clear — your biometrics are within normal range
🟡 Amber	3.5–5.9	Moderate — some signals are off, worth paying attention
🔴 Red	6.0–10	Elevated Risk — Celion will send you a check-in notification
Do I need to run a mile to trigger an alert?
No. Running actually gives you healthy biometrics. The signals Celion watches for are signs of stress and burnout, not physical exertion.

The things that naturally raise your risk score are:

What triggers an anomaly	Why it matters
Poor sleep (less hours than usual, low sleep quality score)	Sleep disruption is the #1 self-reported pre-relapse signal
Low HRV (Heart Rate Variability drops)	HRV decline is the strongest physiological predictor of relapse — often shows 48–72h before
Elevated resting heart rate (higher than your personal average when not exercising)	Stress and anxiety raise resting HR
Low Oura Readiness score	A composite of recovery, HRV, sleep, and temperature
High Fitbit Stress score	Built-in stress detection from Fitbit's algorithm
Reduced activity (fewer steps than your usual baseline)	Withdrawal from activity is a behavioral warning sign
Skin/body temperature elevation	Can indicate illness or physiological stress
The most effective way to trigger a test alert is to have a bad night of sleep — or several in a row. Two or three nights of poor sleep will almost always generate anomalies across multiple signal types, which triggers the risk score multiplier and pushes you into the moderate/elevated zone faster.

How long until I see real results?
Timeline	What happens
Day 1 — connect device	First sync runs immediately. Firestore receives baseline readings. Dashboard shows "No signals yet"
Day 2–4	Celion accumulates data. Still likely "No signals yet" unless you have prior Health app history
Day 5+	Baseline established for most signal types. Anomalies start appearing if biometrics shift
Day 7–14	Risk score becomes more accurate as the rolling window fills in
Pro tip for beta testers: If your iPhone already has months of Apple Health data from a previous app or Apple Watch, connect Apple Watch/HealthKit first. Celion will pull the last 14 days of that existing data, and you may see a baseline and risk score on the very first day.

What happens when risk score hits 6.0+?
You receive a push notification from Celion — even if the app is closed.

Sample notifications you might receive:

"Hey — it's been a couple of heavy days. I'm here if you need me."
"Just checking in. How are you holding up today?"
"Celion here. A quick check-in can make a difference."

If risk score is ≥ 8.0:

"Hey — just checking in. How are you doing right now?"
"Celion here. Want to talk through what's on your mind?"
Tapping the notification opens Celion Chat directly — so you can talk to your AI recovery guide immediately.

Managing your devices (after setup)
From the Wearables screen, tap Manage Devices to:

Disconnect a device (shows a warning about pausing signal tracking)
Replace one device with another (e.g. switch from Fitbit to Oura Ring)
Add another device on top of existing ones
Sync now manually (instead of waiting for the 6-hour background sync)
Beta tester checklist
 Opened the wearables onboarding wizard (first-time flow)
 Connected at least one device
 Saw the Signal Dashboard for the first time (empty state)
 Waited 5+ days and confirmed risk score appears
 Had a poor sleep night and checked if an anomaly was detected
 Received a Celion check-in push notification (requires risk ≥ 6.0)
 Tapped the notification and confirmed it opened Celion Chat
 Tried disconnecting and reconnecting a device
 Tried the Replace device flow
 Used the manual Sync button in Manage Devices
PART 2 — DEVELOPER GUIDE
What a developer needs to do to run and test the wearables feature

Prerequisites
Register developer apps (one-time)
Fitbit

Go to https://dev.fitbit.com/apps/new
App type: Personal, OAuth type: Personal
Callback URL: sobersynq://callback
Copy Client ID and Client Secret

Oura Ring

Go to https://developer.ouraring.com/
Redirect URI: sobersynq://oura-callback
Copy Client ID and Client Secret
Run with API keys injected
flutter run \
  --dart-define=FITBIT_CLIENT_ID=<your_fitbit_id> \
  --dart-define=FITBIT_CLIENT_SECRET=<your_fitbit_secret> \
  --dart-define=OURA_CLIENT_ID=<your_oura_id> \
  --dart-define=OURA_CLIENT_SECRET=<your_oura_secret> \
  --dart-define=GROK_API_KEY=<your_grok_key> \
  --dart-define=GCP_API_KEY=<your_gcp_key>
Without the FITBIT_CLIENT_ID / OURA_CLIENT_ID keys, isConfigured returns false and the Connect button shows "Needs API keys to activate" and is disabled.

Device requirements
Feature	iOS Simulator	Physical iPhone	Android Emulator	Physical Android
Apple Watch / HealthKit	⚠️ limited	✅ full	✗	✗
Fitbit OAuth	✅	✅	✅	✅
Oura OAuth	✅	✅	✅	✅
Background sync	✗	✅	✗	✅
iOS Simulator + HealthKit: Seed test data via Simulator → Settings → Developer → Health Sample Data → Generate or manually in the Simulator's Health app.

OAuth flows (exact technical detail)
Fitbit
Auth URL: https://www.fitbit.com/oauth2/authorize?response_type=code&client_id=...&redirect_uri=sobersynq://callback&scope=heartrate+sleep+activity+profile
Token exchange: POST to https://api.fitbit.com/oauth2/token — Basic Auth with base64(clientId:clientSecret)
Callback: sobersynq://callback?code=AUTH_CODE — handled by _handleDeepLink() in main.dart
Tokens stored: fitbit_access_token, fitbit_refresh_token, fitbit_token_expiry in FlutterSecureStorage
Auto-refresh: fires when token is < 5 min from expiry
Oura
Auth URL: https://cloud.ouraring.com/oauth/authorize?response_type=code&client_id=...&redirect_uri=sobersynq://oura-callback&scope=daily+heartrate+spo2+sleep+personal
Token exchange: POST to https://api.ouraring.com/oauth/token — credentials in request body (not Basic Auth)
Callback: sobersynq://oura-callback?code=AUTH_CODE
Tokens stored: oura_access_token, oura_refresh_token, oura_token_expiry
HealthKit
No OAuth — uses iOS system permission sheet
requestPermissions() → health.requestAuthorization()
No API keys needed
What syncs and where it goes in Firestore
After SignalVaultService.performSync(uid) runs:

users/{uid}/
  baselines/{signalType}     ← mean, stdDev, min, max, sampleCount (1 doc per signal)
  signals/{eventId}          ← only anomalies (deviation > 1 SD from baseline)
  riskScores/{YYYY-MM-DD}    ← daily risk score + level (low/moderate/high)
  lastSignalSync             ← timestamp field on user doc
If signals/ is empty after sync → no readings deviated > 1 SD. Biometrics are within normal range.

Baseline requirements
Minimum 5 readings per signal type before anomaly detection activates (hardcoded in baseline_calculator.dart line 13)
Rolling 14-day window (line 12)
Anomaly = deviation from personal mean measured in standard deviations:
Mild: 1.0–1.5 SD
Moderate: 1.5–2.5 SD
Severe: > 2.5 SD
Risk score multipliers
Condition	Multiplier
3+ different signals anomalous	× 1.3
5+ different signals	× 1.5
3+ consecutive anomalous days	× 1.2
5+ consecutive days	× 1.4
Score clamped to 0–10. High risk threshold = 6.0.

Background sync
WearablesBackgroundSync.initialize() is awaited in _initializePostLaunchServices()
WearablesBackgroundSync.start() is called automatically when:
A device is first connected (in controller _maybeStartBackgroundSync())
App launches and a device is already connected (in _initializePostLaunchServices())
Runs every 6 hours via BGTaskScheduler (iOS) / WorkManager (Android)
# Verify background sync in logs:
adb logcat | grep "WearablesSync"          # Android
# iOS: Console.app → filter "WearablesSync"
Deep link testing (without going through full OAuth)
# iOS Simulator — simulate Fitbit callback:
xcrun simctl openurl booted "sobersynq://callback?code=testcode123"

# iOS Simulator — simulate Oura callback:
xcrun simctl openurl booted "sobersynq://oura-callback?code=testcode123"

# Android emulator:
adb shell am start -a android.intent.action.VIEW -d "sobersynq://callback?code=testcode123"
Note: These will invoke handleCallback() which will attempt a real token exchange — the code will be invalid. This only tests that the deep link routing reaches the right handler. For full OAuth testing, use a real account.

Push notification (risk ≥ 6.0)
Triggered by Firebase Cloud Function onSignalEventCreated (in functions/index.js)
Fires when a severe severity signal event is written to Firestore
Checks if 7-day risk score ≥ 6.0 → sends FCM push to user's device
Notification taps open /chat (Celion Chat)
Requires user's fcmToken field to be set in their Firestore user doc
Key files
File	Purpose
fitbit_service.dart	OAuth + REST client
oura_service.dart	OAuth + REST client
health_kit_service.dart	HealthKit permissions + fetch
signal_vault_service.dart	Sync pipeline + Firestore writes
baseline_calculator.dart	Anomaly detection (min 5 samples)
wearables_background_sync.dart	6-hour periodic sync
main.dart	_handleDeepLink() + _initDeepLinks()
wearables_controller.dart	State + _maybeStartBackgroundSync()
wearables_onboarding_page.dart	4-step onboarding wizard
device_management_screen.dart	Disconnect / Replace / Add
signal_dashboard_screen.dart	Risk score + chart + signal tiles
Add Comment