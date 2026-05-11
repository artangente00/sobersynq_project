import 'dart:async';

import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/safeguard_config.dart';
import 'safeguard_service.dart';

class SafeGuardIosEnforcementService extends GetxService {
  static const MethodChannel _channel = MethodChannel(
    'soberSynq/safeguard_ios',
  );

  StreamSubscription<User?>? _authSub;
  StreamSubscription<SafeGuardConfig?>? _cfgSub;

  bool _authorized = false;

  Future<SafeGuardIosEnforcementService> init() async {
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

  Future<void> openPicker() async {
    if (!GetPlatform.isIOS) return;
    try {
      await _ensureAuthorized();
      final didPresent = await _channel.invokeMethod<bool>('presentPicker');
      if (didPresent != true) {
        try {
          await _channel.invokeMethod('openSystemSettings');
        } catch (_) {
          // ignore: avoid_print
          print('SafeGuard iOS open settings failed');
        }
      }
    } catch (_) {
      try {
        await _channel.invokeMethod('openSystemSettings');
      } catch (_) {
        // ignore: avoid_print
        print('SafeGuard iOS open settings failed');
      }
    }
  }

  Future<bool> isAuthorized() async {
    if (!GetPlatform.isIOS) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('isAuthorized');
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasSelection() async {
    if (!GetPlatform.isIOS) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('hasSelection');
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, bool>> selectionStatus() async {
    if (!GetPlatform.isIOS) {
      return {'apps': false, 'categories': false, 'webDomains': false};
    }
    try {
      final raw = await _channel.invokeMethod<Map>('selectionStatus');
      final map = raw ?? const <dynamic, dynamic>{};
      return {
        'apps': map['apps'] == true,
        'categories': map['categories'] == true,
        'webDomains': map['webDomains'] == true,
      };
    } catch (_) {
      return {'apps': false, 'categories': false, 'webDomains': false};
    }
  }

  Future<void> _ensureAuthorized() async {
    if (!GetPlatform.isIOS) return;
    if (_authorized) return;
    try {
      final ok = await _channel.invokeMethod<bool>('requestAuthorization');
      _authorized = ok == true;
    } catch (_) {
      _authorized = false;
    }
  }

  Future<void> _apply(SafeGuardConfig cfg) async {
    if (!GetPlatform.isIOS) return;

    if (cfg.enabled) {
      try {
        await _ensureAuthorized();
        await _channel.invokeMethod('apply', {
          'enabled': true,
          'applyApps':
              cfg.blockDatingApps ||
              cfg.blockSocialMedia ||
              cfg.preventAppInstall,
          'applyCategories':
              cfg.blockDatingApps ||
              cfg.blockSocialMedia ||
              cfg.preventAppInstall,
          'applyWebDomains': cfg.blockAdultContent,
        });
      } catch (_) {
        // ignore: avoid_print
        print('SafeGuard iOS apply failed');
        try {
          await _channel.invokeMethod('openSystemSettings');
        } catch (_) {}
      }
    } else {
      try {
        await _channel.invokeMethod('clear');
      } catch (_) {
        // ignore: avoid_print
        print('SafeGuard iOS clear failed');
      }
    }
  }
}
