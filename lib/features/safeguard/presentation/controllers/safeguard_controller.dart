import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/models/emergency_contact.dart';
import '../../../../core/services/emergency_contacts_service.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../models/safeguard_activity.dart';
import '../../models/safeguard_config.dart';
import '../../models/safeguard_override_request.dart';
import '../../services/safeguard_service.dart';
import '../../services/safeguard_android_enforcement_service.dart';
import '../../services/safeguard_ios_enforcement_service.dart';

class SafeGuardController extends GetxController {
  static const Set<String> _autoLockedProtectionKeys = {
    'blockAdultContent',
    'blockDatingApps',
    'blockSocialMedia',
    'preventAppInstall',
  };
  final EmergencyContactsService _emergencyContactsService =
      EmergencyContactsService();
  final SafeGuardService _svc = Get.find<SafeGuardService>();
  final FirebaseAuthService _auth = Get.find<FirebaseAuthService>();
  final SafeGuardAndroidEnforcementService _android =
      Get.find<SafeGuardAndroidEnforcementService>();
  final SafeGuardIosEnforcementService _ios =
      Get.find<SafeGuardIosEnforcementService>();

  final RxBool isPartnerView = false.obs;
  final RxString selectedUserId = ''.obs;
  final RxList<String> partnerLinkedUserIds = <String>[].obs;
  final RxMap<String, String> userNames = <String, String>{}.obs;

  final Rxn<SafeGuardConfig> config = Rxn<SafeGuardConfig>();
  final RxList<SafeGuardActivity> recentActivity = <SafeGuardActivity>[].obs;
  final RxList<SafeGuardOverrideRequest> overrideRequests =
      <SafeGuardOverrideRequest>[].obs;
  final RxList<Map<String, dynamic>> incomingPartnerRequests =
      <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> outgoingPartnerRequests =
      <Map<String, dynamic>>[].obs;
  final RxList<EmergencyContact> approvedContacts = <EmergencyContact>[].obs;
  final RxBool isLoadingApprovedContacts = false.obs;

  final Rx<Duration> overrideCountdown = Duration.zero.obs;
  final Rxn<DateTime> _localOverrideWaitUntil = Rxn<DateTime>();
  final RxString _localOverrideRequestId = ''.obs;
  Timer? _ticker;
  bool _didExpirePendingOverride = false;

  StreamSubscription? _cfgSub;
  StreamSubscription? _activitySub;
  StreamSubscription? _overrideSub;
  StreamSubscription? _incomingPartnerReqSub;
  StreamSubscription? _outgoingPartnerReqSub;

  String? get _me => _auth.currentUser?.uid;

  String? get targetUserId {
    if (isPartnerView.value) {
      return selectedUserId.value.isEmpty ? null : selectedUserId.value;
    }
    return _me;
  }

  bool get canCurrentActorToggleEnabled {
    final cfg = config.value;
    final me = _me;
    if (cfg == null || me == null) return false;

    if (isPartnerView.value) {
      if (targetUserId == null) return false;
      return (cfg.partnerUid ?? '').isNotEmpty &&
          cfg.partnerVerified &&
          cfg.partnerUid == me;
    }

    final hasVerifiedSponsor =
        (cfg.partnerUid ?? '').isNotEmpty && cfg.partnerVerified;
    if (hasVerifiedSponsor) return false;

    // User can turn it ON once. Turning it OFF is sponsor-controlled.
    return !cfg.enabled;
  }

  String? get enabledToggleLockReason {
    final cfg = config.value;
    final me = _me;
    if (cfg == null) return null;
    if (me == null) return 'Sign in required.';

    if (isPartnerView.value) {
      if (targetUserId == null) return 'Select a linked user first.';
      if ((cfg.partnerUid ?? '').isEmpty || !cfg.partnerVerified) {
        return 'No verified sponsor is linked to this user.';
      }
      if (cfg.partnerUid != me) {
        return 'Only the assigned sponsor can turn SafeGuard on/off.';
      }
      return null;
    }

    final hasSponsor = (cfg.partnerUid ?? '').isNotEmpty && cfg.partnerVerified;
    if (!hasSponsor && cfg.enabled) {
      return 'SafeGuard is locked ON. Only your sponsor can turn it off.';
    }
    if (!hasSponsor) {
      return null;
    }
    return 'Only your sponsor can turn SafeGuard on/off.';
  }

  bool get hasPendingOutgoingPartnerRequest {
    return outgoingPartnerRequests.any(
      (r) => (r['status']?.toString() ?? '') == 'pending',
    );
  }

  String? get latestOutgoingPartnerRequestStatus {
    if (outgoingPartnerRequests.isEmpty) return null;
    return outgoingPartnerRequests.first['status']?.toString();
  }

  String? get latestOutgoingPartnerRequestPartnerName {
    if (outgoingPartnerRequests.isEmpty) return null;
    final item = outgoingPartnerRequests.first;
    final name = (item['partnerName']?.toString() ?? '').trim();
    if (name.isNotEmpty) return name;
    final email = (item['partnerEmail']?.toString() ?? '').trim();
    return email.isEmpty ? null : email;
  }

  @override
  void onInit() {
    super.onInit();
    _bindForCurrentMode();
    _bindPartnerRequests();
    refreshApprovedContacts();
  }

  @override
  void onClose() {
    _ticker?.cancel();
    _cfgSub?.cancel();
    _activitySub?.cancel();
    _overrideSub?.cancel();
    _incomingPartnerReqSub?.cancel();
    _outgoingPartnerReqSub?.cancel();
    super.onClose();
  }

  Future<void> toggleView(bool partner) async {
    if (isPartnerView.value == partner) return;
    isPartnerView.value = partner;

    if (partner) {
      await _loadPartnerLinkedUsers();
      if (selectedUserId.value.isEmpty && partnerLinkedUserIds.isNotEmpty) {
        selectedUserId.value = partnerLinkedUserIds.first;
      }
    } else {
      selectedUserId.value = '';
    }

    _bindForCurrentMode();
  }

  Future<void> selectPartnerUser(String userId) async {
    selectedUserId.value = userId;
    _bindForCurrentMode();
  }

  Future<void> _loadPartnerLinkedUsers() async {
    final me = _me;
    if (me == null) return;
    final ids = await _svc.getPartnerLinkedUserIds(me);
    partnerLinkedUserIds.assignAll(ids);

    for (final uid in ids) {
      userNames[uid] = userNames[uid] ?? _shortUid(uid);
      final profile = await _svc.getUserProfile(uid);
      final name = (profile?['fullName'] as String?)?.trim();
      if (name != null && name.isNotEmpty) userNames[uid] = name;
    }
  }

  void _bindForCurrentMode() {
    _ticker?.cancel();
    _cfgSub?.cancel();
    _activitySub?.cancel();
    _overrideSub?.cancel();

    final userId = targetUserId;
    if (userId == null) return;

    _svc.ensureConfig(userId);
    final me = _me;
    if (me != null) {
      _svc.registerCurrentDevice(uid: me);
    }

    _cfgSub = _svc.watchConfig(userId).listen((cfg) {
      if (cfg == null) return;
      config.value = cfg;
    });

    _activitySub = _svc.watchRecentActivity(userId).listen((items) {
      recentActivity.assignAll(items);
    });

    _overrideSub = _svc.watchOverrideRequestsForUser(userId).listen((items) {
      overrideRequests.assignAll(items);
      _startOverrideTickerIfNeeded();
    });
  }

  void _bindPartnerRequests() {
    _incomingPartnerReqSub?.cancel();
    _outgoingPartnerReqSub?.cancel();
    final me = _me;
    if (me == null) return;

    _incomingPartnerReqSub = _svc.watchIncomingPartnerRequests(me).listen((
      items,
    ) {
      incomingPartnerRequests.assignAll(items);
    });

    _outgoingPartnerReqSub = _svc.watchOutgoingPartnerRequests(me).listen((
      items,
    ) {
      outgoingPartnerRequests.assignAll(items);
    });
  }

  void _startOverrideTickerIfNeeded() {
    _ticker?.cancel();
    _didExpirePendingOverride = false;
    final pending = overrideRequests.firstWhereOrNull(
      (r) => r.status == 'pending',
    );

    // If we don't have the remote doc yet (Firestore delay), use local waitUntil
    // so the UI shows the timer immediately after requesting.
    final localWaitUntil = _localOverrideWaitUntil.value;

    if (pending == null && localWaitUntil == null) {
      overrideCountdown.value = Duration.zero;
      return;
    }

    void tick() {
      final now = DateTime.now();
      final waitUntil = pending?.waitUntil ?? localWaitUntil!;
      final remaining = waitUntil.difference(now);
      if (remaining.isNegative) {
        overrideCountdown.value = Duration.zero;
        if (pending != null && !_didExpirePendingOverride) {
          _didExpirePendingOverride = true;
          _svc.expireOverrideRequestIfNeeded(pending.id);
        }
        return;
      }
      overrideCountdown.value = remaining;
    }

    tick();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  SafeGuardOverrideRequest? get effectivePendingOverride {
    final remotePending = overrideRequests.firstWhereOrNull(
      (r) => r.status == 'pending',
    );
    if (remotePending != null) return remotePending;
    final waitUntil = _localOverrideWaitUntil.value;
    if (waitUntil == null) return null;
    return SafeGuardOverrideRequest(
      id: _localOverrideRequestId.value.isEmpty
          ? 'local'
          : _localOverrideRequestId.value,
      userId: _me ?? '',
      partnerUid: null,
      reason: '',
      waitMinutes: 30,
      createdAt: DateTime.now(),
      waitUntil: waitUntil,
      status: 'pending',
      approvedBy: null,
      decisionAt: null,
    );
  }

  void _clearLocalOverride() {
    _localOverrideWaitUntil.value = null;
    _localOverrideRequestId.value = '';
  }

  void dismissOverrideUi() {
    _ticker?.cancel();
    overrideCountdown.value = Duration.zero;
    _clearLocalOverride();
  }

  Future<void> setEnabled(bool enabled) async {
    final userId = targetUserId;
    final me = _me;
    if (userId == null || me == null) return;

    try {
      await _svc.setEnabled(userId, enabled, actorUid: me);
    } catch (e) {
      final msg = e is StateError ? e.message : 'Unable to update SafeGuard.';
      Get.snackbar('SafeGuard locked', msg);
    }
  }

  Future<void> setBoolSetting(String key, bool value) async {
    final userId = targetUserId;
    if (userId == null) return;
    final cfg = config.value;
    if (cfg != null &&
        cfg.enabled &&
        value == false &&
        _autoLockedProtectionKeys.contains(key)) {
      Get.snackbar(
        'Locked while SafeGuard is active',
        'Turn off Android Accessibility for Sober Synq SafeGuard to pause blocking.',
      );
      return;
    }
    await _svc.patchConfig(userId, {key: value});
    await _svc.logActivity(
      userId: userId,
      type: 'config_change',
      action: 'Setting updated: $key',
      severity: 'low',
      metadata: {'key': key, 'value': value},
    );
  }

  Future<void> setScheduleTimes({String? start, String? end}) async {
    final userId = targetUserId;
    if (userId == null) return;
    final patch = <String, dynamic>{};
    if (start != null) patch['scheduleStart'] = start;
    if (end != null) patch['scheduleEnd'] = end;
    if (patch.isEmpty) return;
    await _svc.patchConfig(userId, patch);
    await _svc.logActivity(
      userId: userId,
      type: 'config_change',
      action: 'Schedule updated',
      severity: 'low',
    );
  }

  Future<void> refreshApprovedContacts() async {
    try {
      isLoadingApprovedContacts.value = true;
      final contacts = await _emergencyContactsService.getSelectedContacts();
      approvedContacts.assignAll(contacts);
    } catch (_) {
      approvedContacts.clear();
    } finally {
      isLoadingApprovedContacts.value = false;
    }
  }

  Future<void> requestOverride({
    required String reason,
    int waitMinutes = 30,
  }) async {
    final me = _me;
    if (me == null) return;
    _localOverrideWaitUntil.value = DateTime.now().add(
      Duration(minutes: waitMinutes),
    );
    _localOverrideRequestId.value = '';
    _startOverrideTickerIfNeeded();

    final id = await _svc.requestEmergencyOverride(
      userId: me,
      reason: reason,
      waitMinutes: waitMinutes,
    );
    _localOverrideRequestId.value = id;
  }

  Future<void> cancelOverride(String requestId) async {
    final me = _me;
    if (me == null) return;
    // Optimistic UI update
    overrideRequests.removeWhere((r) => r.id == requestId);
    if (_localOverrideRequestId.value == requestId || requestId == 'local') {
      dismissOverrideUi();
    }

    if (requestId == 'local' || requestId.trim().isEmpty) return;
    await _svc.cancelOverrideRequest(requestId: requestId, canceledByUid: me);
  }

  Future<void> approveOrDenyOverride({
    required String requestId,
    required bool approve,
  }) async {
    final me = _me;
    if (me == null) return;
    await _svc.decideOverrideRequest(
      requestId: requestId,
      approve: approve,
      decidedByUid: me,
    );
  }

  Future<void> linkPartnerByEmail(String email) async {
    final me = _me;
    if (me == null) return;
    final partnerUid = await _svc.lookupUserIdByEmail(email);
    if (partnerUid == null) {
      Get.snackbar('Not found', 'No user with that email.');
      return;
    }
    final profile = await _svc.getUserProfile(partnerUid);
    final partnerName = (profile?['fullName'] as String?)?.trim();
    await _svc.linkPartner(
      userId: me,
      partnerUid: partnerUid,
      partnerEmail: email.trim().toLowerCase(),
      partnerName: (partnerName == null || partnerName.isEmpty)
          ? _shortUid(partnerUid)
          : partnerName,
    );
    Get.snackbar(
      'Request sent',
      'Partner request sent. They must accept before SafeGuard can be enabled.',
    );
  }

  Future<List<Map<String, dynamic>>> searchPartnerCandidates(String query) {
    return _svc.searchPartnerCandidates(query, excludeUid: _me);
  }

  Future<void> linkPartnerCandidate(Map<String, dynamic> candidate) async {
    final me = _me;
    if (me == null) return;
    final partnerUid = (candidate['uid'] ?? '').toString().trim();
    if (partnerUid.isEmpty) return;

    final rawEmail = (candidate['email'] ?? '').toString().trim().toLowerCase();
    final profile = await _svc.getUserProfile(partnerUid);
    final profileEmail = (profile?['email'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final partnerEmail = rawEmail.isNotEmpty ? rawEmail : profileEmail;
    if (partnerEmail.isEmpty) {
      Get.snackbar('Unavailable', 'Selected user has no email on profile.');
      return;
    }

    final profileName = (profile?['fullName'] as String?)?.trim();
    final nameFromCandidate = (candidate['fullName'] ?? '').toString().trim();
    final partnerName = (profileName == null || profileName.isEmpty)
        ? (nameFromCandidate.isEmpty
              ? _shortUid(partnerUid)
              : nameFromCandidate)
        : profileName;

    await _svc.linkPartner(
      userId: me,
      partnerUid: partnerUid,
      partnerEmail: partnerEmail,
      partnerName: partnerName,
    );
    Get.snackbar(
      'Request sent',
      'Partner request sent. They must accept before SafeGuard can be enabled.',
    );
  }

  Future<void> respondToPartnerRequest({
    required String requestId,
    required bool approve,
  }) async {
    final me = _me;
    if (me == null) return;
    await _svc.decidePartnerRequest(
      requestId: requestId,
      approve: approve,
      decidedByUid: me,
    );
  }

  Future<void> unlinkPartner() async {
    final me = _me;
    if (me == null) return;
    await _svc.unlinkPartner(me);
  }

  Future<void> openIosPicker() async {
    await _ios.openPicker();
  }

  Future<void> ensureIosSelectionForSetting(String key) async {
    if (!GetPlatform.isIOS) return;
    if (isPartnerView.value) return;

    final authorized = await _ios.isAuthorized();
    if (!authorized) {
      await _ios.openPicker();
      return;
    }

    final status = await _ios.selectionStatus();
    final needsAppsOrCategories =
        key == 'blockDatingApps' ||
        key == 'blockSocialMedia' ||
        key == 'preventAppInstall' ||
        key == 'restrictCalls' ||
        key == 'restrictMessaging';
    final needsWebDomains = key == 'blockAdultContent';

    final okAppsOrCategories =
        status['apps'] == true || status['categories'] == true;
    final okWebDomains = status['webDomains'] == true;

    if ((needsAppsOrCategories && !okAppsOrCategories) ||
        (needsWebDomains && !okWebDomains)) {
      await _ios.openPicker();
    }
  }

  Future<void> autoPromptIosSetupIfNeeded() async {
    if (!GetPlatform.isIOS) return;
    final authorized = await _ios.isAuthorized();
    if (!authorized) {
      await _ios.openPicker();
      return;
    }
    final hasSelection = await _ios.hasSelection();
    if (!hasSelection) {
      await _ios.openPicker();
    }
  }

  Future<void> openAndroidAccessibilitySettings() async {
    await _android.openAccessibilitySettings();
  }

  Future<bool> openAndroidPrivateDnsSettings() async {
    return _android.openPrivateDnsSettings();
  }

  Future<bool> isAndroidAccessibilityEnabled() {
    return _android.isAccessibilityEnabled();
  }

  String _shortUid(String uid) {
    if (uid.length <= 6) return uid;
    return '${uid.substring(0, 3)}…${uid.substring(uid.length - 3)}';
  }
}
