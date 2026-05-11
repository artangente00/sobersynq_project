import 'dart:async';

import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/safeguard_config.dart';
import 'safeguard_service.dart';

class SafeGuardAndroidEnforcementService extends GetxService {
  static const MethodChannel _channel = MethodChannel(
    'soberSynq/safeguard_android',
  );

  StreamSubscription<User?>? _authSub;
  StreamSubscription<SafeGuardConfig?>? _cfgSub;

  Future<SafeGuardAndroidEnforcementService> init() async {
    _authSub?.cancel();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      _cfgSub?.cancel();
      if (user == null) return;
      _cfgSub = Get.find<SafeGuardService>().watchConfig(user.uid).listen((
        cfg,
      ) {
        if (cfg == null) return;
        _apply(cfg);
      });
    });
    return this;
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _cfgSub?.cancel();
    super.onClose();
  }

  Future<void> openAccessibilitySettings() async {
    if (!GetPlatform.isAndroid) return;
    await _channel.invokeMethod('openAccessibilitySettings');
  }

  Future<bool> openPrivateDnsSettings() async {
    if (!GetPlatform.isAndroid) return false;
    final ok = await _channel.invokeMethod<bool>('openPrivateDnsSettings');
    return ok == true;
  }

  Future<bool> isAccessibilityEnabled() async {
    if (!GetPlatform.isAndroid) return false;
    final v = await _channel.invokeMethod<bool>('isAccessibilityEnabled');
    return v == true;
  }

  Future<void> _apply(SafeGuardConfig cfg) async {
    if (!GetPlatform.isAndroid) return;

    final packages = <String>{..._curatedPackages(cfg)}.toList();

    try {
      await _channel.invokeMethod('setBlockedPackages', {'packages': packages});
      await _channel.invokeMethod('setEnabled', {'enabled': cfg.enabled});
      await _channel.invokeMethod('setAdultDnsVpnEnabled', {
        'enabled': cfg.enabled && cfg.blockAdultContent,
      });
    } catch (_) {
      // ignore: avoid_print
      print('SafeGuard Android apply failed');
    }
  }

  List<String> _curatedPackages(SafeGuardConfig cfg) {
    final out = <String>[];
    if (cfg.blockDatingApps) {
      out.addAll(const [
        'com.tinder',
        'com.bumble.app',
        'co.hinge.app',
        'com.grindrapp.android',
        'com.okcupid.okcupid',
        'com.match.android.matchmobile',
        'com.pof.android',
        'com.happn',
        // Best-effort: some popular variants (may differ by region/build).
        'com.coffeemeetsbagel',
        'com.badoo.mobile',
      ]);
    }
    if (cfg.blockSocialMedia) {
      out.addAll(const [
        'com.instagram.android',
        'com.zhiliaoapp.musically', // TikTok
        'com.facebook.katana',
        'com.facebook.orca', // Messenger
        'com.snapchat.android',
        'com.twitter.android',
        'com.reddit.frontpage',
        'com.google.android.youtube',
        'com.google.android.apps.youtube.music',
        'com.discord',
        'org.telegram.messenger',
        'org.telegram.messenger.web',
        'com.whatsapp',
        'com.instagram.barcelona', // Threads
        'com.pinterest',
      ]);
    }
    if (cfg.preventAppInstall) {
      // Best-effort: block common app stores and installers to reduce installs.
      out.addAll(const [
        'com.android.vending', // Google Play Store
        'com.google.android.packageinstaller', // legacy
        'com.android.packageinstaller', // AOSP
        'com.samsung.android.packageinstaller', // Samsung
        'com.sec.android.app.samsungapps', // Galaxy Store
        'com.amazon.venezia', // Amazon Appstore
      ]);
    }
    return out;
  }
}
