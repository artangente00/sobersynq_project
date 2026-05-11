# SafeGuard Mode (Android) Setup

Android enforcement in this repo uses an **AccessibilityService** to prevent launching selected apps when SafeGuard is ON.

## What it does

- When a blocked app is opened, SafeGuard sends the user to the Home screen.
- The list of blocked apps is selected inside the SafeGuard screen in Flutter.

## Enable it

1. Open: Profile → All Features → SafeGuard Mode
2. Tap: **Enable SafeGuard blocker (Accessibility)**
3. Turn on **Sober Synq SafeGuard** in Accessibility settings
4. Tap **Choose blocked apps (Android)** and select apps
5. Toggle **SafeGuard ON**

## Limitations

- This blocks apps, not all websites system-wide.
- Some Android OEMs may behave differently with accessibility restrictions.

