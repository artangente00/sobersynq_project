import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/models/emergency_contact.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/safeguard_controller.dart';

class SafeGuardPage extends StatefulWidget {
  const SafeGuardPage({super.key});

  @override
  State<SafeGuardPage> createState() => _SafeGuardPageState();
}

class _SafeGuardPageState extends State<SafeGuardPage>
    with WidgetsBindingObserver {
  bool _didPromptAndroidAccessibility = false;
  bool _androidAccessibilityCheckScheduled = false;
  bool _didPromptIosPicker = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (!Get.isRegistered<SafeGuardController>()) return;
    final controller = Get.find<SafeGuardController>();
    controller.refreshApprovedContacts();

    if (GetPlatform.isAndroid && !_androidAccessibilityCheckScheduled) {
      _androidAccessibilityCheckScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        _androidAccessibilityCheckScheduled = false;
        if (!mounted) return;
        await _checkAndMaybePromptAndroidAccessibility(controller);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SafeGuardController());

    if (GetPlatform.isAndroid && !_didPromptAndroidAccessibility) {
      _didPromptAndroidAccessibility = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await _checkAndMaybePromptAndroidAccessibility(controller);
      });
    }

    if (GetPlatform.isIOS && !_didPromptIosPicker) {
      _didPromptIosPicker = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await controller.autoPromptIosSetupIfNeeded();
      });
    }

    return Scaffold(
      backgroundColor: const Color(0xFF080515),
      body: CustomBackground(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x880E0826), Color(0xAA05030F), Color(0xCC000000)],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _header(),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                  child: _viewSwitcher(controller),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: UiScale.s(20),
                          vertical: UiScale.s(16),
                        ),
                        child: Obx(() {
                          final isPartner = controller.isPartnerView.value;
                          final cfg = controller.config.value;
                          final enabled = cfg?.enabled ?? false;
                          final partnerPreviewReadOnly =
                              isPartner &&
                              controller.partnerLinkedUserIds.isEmpty;

                          return IgnorePointer(
                            ignoring: partnerPreviewReadOnly,
                            child: Column(
                              children: [
                                if (isPartner) ...[
                                  _partnerSelector(controller),
                                  SizedBox(height: UiScale.s(12)),
                                  _incomingPartnerRequestsCard(controller),
                                  SizedBox(height: UiScale.s(12)),
                                ],
                                _statusCard(enabled, controller),
                                SizedBox(height: UiScale.s(12)),
                                _protectionsCard(controller, enabled),
                                SizedBox(height: UiScale.s(12)),
                                if (!isPartner) ...[
                                  _partnerCard(controller),
                                  SizedBox(height: UiScale.s(12)),
                                ],
                                _approvedContactsCard(controller),
                                SizedBox(height: UiScale.s(12)),
                                if (!isPartner) _overrideCard(controller),
                                if (isPartner)
                                  _pendingOverridesCard(controller),
                                SizedBox(height: UiScale.s(12)),
                                _activityCard(controller),
                                SizedBox(height: UiScale.s(8)),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(10),
      ),
      child: Row(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Get.back(),
            child: Container(
              width: UiScale.s(46),
              height: UiScale.s(46),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x22120B32),
                border: Border.all(color: const Color(0xFF8268FF), width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x804A9CFF),
                    blurRadius: 16,
                    spreadRadius: -4,
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.arrow_back,
                  color: const Color(0xFFF2EDFF),
                  size: UiScale.s(24),
                ),
              ),
            ),
          ),
          const Spacer(),
          Text(
            'SafeGuard Mode',
            style: AppTheme.headingMedium.copyWith(
              fontSize: UiScale.s(20),
              fontWeight: FontWeight.w800,
              color: const Color(0xFFF0ECFF),
            ),
          ),
          const Spacer(),
          SizedBox(width: UiScale.s(46)),
        ],
      ),
    );
  }

  static const _kAndroidAccessibilityEverEnabledKey =
      'safeguard_android_accessibility_ever_enabled_v1';
  static const _kAndroidAccessibilityLastKnownEnabledKey =
      'safeguard_android_accessibility_last_known_enabled_v1';
  static const _kAndroidAccessibilityFirstPromptShownKey =
      'safeguard_android_accessibility_first_prompt_shown_v1';
  static const _kAndroidAccessibilityLastPromptMsKey =
      'safeguard_android_accessibility_last_prompt_ms_v1';

  Future<void> _checkAndMaybePromptAndroidAccessibility(
    SafeGuardController controller,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentEnabled = await controller.isAndroidAccessibilityEnabled();
      if (!mounted) return;

      final lastKnownEnabled =
          prefs.getBool(_kAndroidAccessibilityLastKnownEnabledKey) ?? false;
      final everEnabled =
          prefs.getBool(_kAndroidAccessibilityEverEnabledKey) ?? false;
      final firstPromptShown =
          prefs.getBool(_kAndroidAccessibilityFirstPromptShownKey) ?? false;

      if (currentEnabled) {
        if (!lastKnownEnabled) {
          await prefs.setBool(_kAndroidAccessibilityLastKnownEnabledKey, true);
        }
        if (!everEnabled) {
          await prefs.setBool(_kAndroidAccessibilityEverEnabledKey, true);
        }
        return;
      }

      // If it was enabled before and now it is OFF, show the popup once for
      // this "OFF event" and then wait until it becomes ON again.
      if (lastKnownEnabled) {
        await prefs.setBool(_kAndroidAccessibilityLastKnownEnabledKey, false);
        await _maybeShowAccessibilityPopupWithCooldown(prefs, controller);
        return;
      }

      // First-time setup: show the popup once if it has never been enabled.
      if (!everEnabled && !firstPromptShown) {
        await prefs.setBool(_kAndroidAccessibilityFirstPromptShownKey, true);
        await _maybeShowAccessibilityPopupWithCooldown(prefs, controller);
      }
    } catch (_) {
      // best-effort
    }
  }

  Future<void> _maybeShowAccessibilityPopupWithCooldown(
    SharedPreferences prefs,
    SafeGuardController controller,
  ) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final lastPromptMs =
        prefs.getInt(_kAndroidAccessibilityLastPromptMsKey) ?? 0;
    if (nowMs - lastPromptMs < const Duration(minutes: 2).inMilliseconds) {
      return;
    }
    await prefs.setInt(_kAndroidAccessibilityLastPromptMsKey, nowMs);
    await _showAndroidAccessibilityPrompt(controller);
  }

  Widget _viewSwitcher(SafeGuardController controller) {
    return Obx(() {
      final isPartner = controller.isPartnerView.value;
      return Row(
        children: [
          Expanded(
            child: _segButton(
              label: 'User View',
              active: !isPartner,
              onTap: () => controller.toggleView(false),
            ),
          ),
          SizedBox(width: UiScale.s(10)),
          Expanded(
            child: _segButton(
              label: 'Partner View',
              active: isPartner,
              onTap: () => controller.toggleView(true),
            ),
          ),
        ],
      );
    });
  }

  Widget _segButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: UiScale.s(10)),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [Color(0xFFC465FF), Color(0xFF6B6CFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : const LinearGradient(
                  colors: [Color(0x55140E3D), Color(0x33100D2A)],
                ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active ? const Color(0xFFD39BFF) : const Color(0x665A4FA6),
            width: 1.1,
          ),
          boxShadow: active
              ? const [
                  BoxShadow(
                    color: Color(0xAA8A5CFF),
                    blurRadius: 16,
                    spreadRadius: -6,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: AppTheme.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: UiScale.s(16),
              color: const Color(0xFFF7F2FF),
            ),
          ),
        ),
      ),
    );
  }

  Widget _partnerSelector(SafeGuardController controller) {
    return Obx(() {
      final ids = controller.partnerLinkedUserIds;
      if (ids.isEmpty) {
        return _glowCard(
          borderColor: const Color(0xAA8D7BFF),
          child: Text(
            'No linked users yet. Ask someone to add you as their accountability partner.',
            style: AppTheme.bodyMedium.copyWith(
              color: const Color(0xFFD6CEFA),
              fontSize: 13,
            ),
          ),
        );
      }

      final value = controller.selectedUserId.value.isEmpty
          ? ids.first
          : controller.selectedUserId.value;

      return _glowCard(
        borderColor: const Color(0xAA8D7BFF),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Linked User',
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            SizedBox(height: UiScale.s(10)),
            DropdownButtonFormField<String>(
              initialValue: value,
              dropdownColor: AppTheme.cardColor,
              items: ids
                  .map(
                    (uid) => DropdownMenuItem(
                      value: uid,
                      child: Text(controller.userNames[uid] ?? uid),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                controller.selectPartnerUser(v);
              },
              decoration: InputDecoration(
                filled: true,
                fillColor: AppTheme.surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: const Color(0xFF463C25).withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _statusCard(bool enabled, SafeGuardController controller) {
    final locked = !controller.canCurrentActorToggleEnabled;
    final lockReason = controller.enabledToggleLockReason;
    return _glowCard(
      borderColor: const Color(0xAA8E85FF),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  enabled ? 'Protection Active' : 'Protection Off',
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFF3EEFF),
                  ),
                ),
                SizedBox(height: UiScale.s(4)),
                Text(
                  enabled
                      ? 'Restrictions are currently enforced.'
                      : 'Enable SafeGuard to activate restrictions.',
                  style: AppTheme.bodyMedium.copyWith(
                    color: const Color(0xFFD7CFF9),
                    fontSize: 12.5,
                  ),
                ),
                if (locked && lockReason != null) ...[
                  SizedBox(height: UiScale.s(4)),
                  Text(
                    lockReason,
                    style: AppTheme.bodyMedium.copyWith(
                      color: const Color(0xFFFFB070),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          _neonSwitch(
            value: enabled,
            enabled: !locked,
            onChanged: (v) => _handleProtectionToggle(
              controller: controller,
              currentEnabled: enabled,
              nextEnabled: v,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleProtectionToggle({
    required SafeGuardController controller,
    required bool currentEnabled,
    required bool nextEnabled,
  }) async {
    if (currentEnabled == nextEnabled) return;

    if (GetPlatform.isAndroid && !currentEnabled && nextEnabled) {
      final accepted = await _showAccessibilityDisclosureBeforeEnable();
      if (!accepted) return;
      await controller.setEnabled(true);
      await controller.openAndroidAccessibilitySettings();
      return;
    }

    await controller.setEnabled(nextEnabled);
  }

  Widget _protectionsCard(SafeGuardController controller, bool enabled) {
    return Obx(() {
      final cfg = controller.config.value;
      final locked = controller.isPartnerView.value;
      return _glowCard(
        borderColor: const Color(0xB59E786F),
        glowColor: const Color(0x44FFB6A0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Protections',
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 17,
                color: const Color(0xFFF2EDFF),
              ),
            ),
            SizedBox(height: UiScale.s(8)),
            if (GetPlatform.isIOS) ...[
              Opacity(
                opacity: locked ? 0.5 : 1,
                child: IgnorePointer(
                  ignoring: locked,
                  child: _primaryButton(
                    label: 'Edit blocked selection (iOS)',
                    onTap: controller.openIosPicker,
                  ),
                ),
              ),
              SizedBox(height: UiScale.s(10)),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'iOS setup:\n'
                  '- Social media: select the Social Networking category.\n'
                  '- Dating: select the apps you want blocked (Tinder, Bumble, Hinge, Grindr, etc.).\n'
                  '- Prevent installs: include App Store.\n'
                  '- Adult content: add adult websites under Websites.\n',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    height: 1.25,
                  ),
                ),
              ),
              if ((cfg?.preventAppInstall ?? false) == true)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Tip: to prevent installs on iOS, include App Store in your selection.',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
            if (GetPlatform.isAndroid) ...[
              FutureBuilder<bool>(
                future: controller.isAndroidAccessibilityEnabled(),
                builder: (context, snap) {
                  final enabledService = snap.data == true;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      enabledService
                          ? 'Android blocker: ON'
                          : 'Android blocker: OFF (enable Accessibility)',
                      style: AppTheme.bodyMedium.copyWith(
                        color: enabledService
                            ? AppTheme.textSecondary
                            : const Color(0xFFFF5722),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                },
              ),
            ],
            _toggleRow(
              icon: Icons.local_fire_department_rounded,
              iconColor: const Color(0xFFFF8A55),
              label: 'Block adult content',
              value: cfg?.blockAdultContent ?? true,
              enabled:
                  enabled && !locked && !((cfg?.blockAdultContent) ?? true),
              onChanged: (v) async {
                if (GetPlatform.isIOS && v) {
                  await controller.ensureIosSelectionForSetting(
                    'blockAdultContent',
                  );
                }
                await controller.setBoolSetting('blockAdultContent', v);
              },
            ),
            _rowDivider(),
            _toggleRow(
              icon: Icons.favorite_rounded,
              iconColor: const Color(0xFFB67CFF),
              label: 'Block dating apps',
              value: cfg?.blockDatingApps ?? true,
              enabled: enabled && !locked && !((cfg?.blockDatingApps) ?? true),
              onChanged: (v) async {
                if (GetPlatform.isIOS && v) {
                  await controller.ensureIosSelectionForSetting(
                    'blockDatingApps',
                  );
                }
                await controller.setBoolSetting('blockDatingApps', v);
              },
            ),
            _rowDivider(),
            _toggleRow(
              icon: Icons.thumb_up_alt_rounded,
              iconColor: const Color(0xFF7CE5FF),
              label: 'Block social media',
              value: cfg?.blockSocialMedia ?? false,
              enabled:
                  enabled && !locked && !((cfg?.blockSocialMedia) ?? false),
              onChanged: (v) async {
                if (GetPlatform.isIOS && v) {
                  await controller.ensureIosSelectionForSetting(
                    'blockSocialMedia',
                  );
                }
                await controller.setBoolSetting('blockSocialMedia', v);
              },
            ),
            _rowDivider(),
            _toggleRow(
              icon: Icons.download_rounded,
              iconColor: const Color(0xFF9AA2FF),
              label: 'Prevent app installs',
              value: cfg?.preventAppInstall ?? true,
              enabled:
                  enabled && !locked && !((cfg?.preventAppInstall) ?? true),
              onChanged: (v) async {
                if (GetPlatform.isIOS && v) {
                  await controller.ensureIosSelectionForSetting(
                    'preventAppInstall',
                  );
                }
                await controller.setBoolSetting('preventAppInstall', v);
              },
            ),
            _rowDivider(),
            _toggleRow(
              icon: Icons.nights_stay_rounded,
              iconColor: const Color(0xFFFFC96B),
              label:
                  'Night schedule (${cfg?.scheduleStart ?? '18:00'}-${cfg?.scheduleEnd ?? '06:00'})',
              value: cfg?.scheduleEnabled ?? false,
              enabled: enabled && !locked,
              onChanged: (v) => controller.setBoolSetting('scheduleEnabled', v),
            ),
            if (enabled && !locked && (cfg?.scheduleEnabled ?? false)) ...[
              SizedBox(height: UiScale.s(8)),
              Row(
                children: [
                  Expanded(
                    child: _timeButton(
                      label: 'Start',
                      value: cfg?.scheduleStart ?? '18:00',
                      onTap: () => _pickTime(
                        onPicked: (t) => controller.setScheduleTimes(start: t),
                      ),
                    ),
                  ),
                  SizedBox(width: UiScale.s(10)),
                  Expanded(
                    child: _timeButton(
                      label: 'End',
                      value: cfg?.scheduleEnd ?? '06:00',
                      onTap: () => _pickTime(
                        onPicked: (t) => controller.setScheduleTimes(end: t),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _toggleRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0x33120C2F),
              border: Border.all(color: const Color(0x665D51A9)),
              boxShadow: [
                BoxShadow(
                  color: iconColor.withValues(alpha: 0.32),
                  blurRadius: 14,
                  spreadRadius: -4,
                ),
              ],
            ),
            child: Icon(icon, color: iconColor, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                fontSize: 15,
                color: const Color(0xFFEDE7FF),
              ),
            ),
          ),
          _neonSwitch(value: value, enabled: enabled, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _rowDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Container(height: 1, color: const Color(0x40D8CCFF)),
    );
  }

  Widget _timeButton({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF463C25).withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            Text(
              '$label: ',
              style: AppTheme.bodyMedium.copyWith(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
              ),
            ),
            Text(
              value,
              style: AppTheme.bodyMedium.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Icon(Icons.schedule, size: 16, color: AppTheme.textPrimary),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTime({required ValueChanged<String> onPicked}) async {
    final ctx = Get.context;
    if (ctx == null) return;
    final picked = await showTimePicker(
      context: ctx,
      initialTime: const TimeOfDay(hour: 18, minute: 0),
    );
    if (picked == null) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    onPicked('$hh:$mm');
  }

  Widget _partnerCard(SafeGuardController controller) {
    return Obx(() {
      final cfg = controller.config.value;
      final hasPartner = (cfg?.partnerUid ?? '').isNotEmpty;
      final verified = cfg?.partnerVerified == true;
      final pendingOutgoing = controller.hasPendingOutgoingPartnerRequest;
      final latestStatus = controller.latestOutgoingPartnerRequestStatus;
      final partnerLabel =
          controller.latestOutgoingPartnerRequestPartnerName ?? 'partner';
      return _glowCard(
        borderColor: const Color(0xAA8F7BFF),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Accountability Partner',
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            SizedBox(height: UiScale.s(8)),
            Text(
              hasPartner && verified
                  ? 'Linked + approved: ${cfg?.partnerName ?? cfg?.partnerEmail ?? 'Partner'}'
                  : pendingOutgoing
                  ? 'Pending approval from $partnerLabel. They must accept before SafeGuard can be enabled.'
                  : latestStatus == 'denied'
                  ? 'Your last partner request was denied. Send a new request.'
                  : 'Link a partner first. They must accept before SafeGuard can be enabled.',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            SizedBox(height: UiScale.s(10)),
            if (!hasPartner || !verified)
              _primaryButton(
                label: pendingOutgoing
                    ? 'Request Pending'
                    : 'Link Partner by Email',
                onTap: pendingOutgoing
                    ? () {}
                    : () => _linkPartnerDialog(controller),
              )
            else
              _dangerButton(
                label: 'Remove Partner',
                onTap: controller.unlinkPartner,
              ),
          ],
        ),
      );
    });
  }

  Widget _incomingPartnerRequestsCard(SafeGuardController controller) {
    return Obx(() {
      final requests = controller.incomingPartnerRequests;
      if (requests.isEmpty) {
        return _glowCard(
          borderColor: const Color(0x6650C9FF),
          child: Text(
            'No pending partner requests.',
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
          ),
        );
      }
      return _glowCard(
        borderColor: const Color(0x9950C9FF),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Partner Requests',
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            SizedBox(height: UiScale.s(8)),
            ...requests.map((r) {
              final id = (r['id']?.toString() ?? '').trim();
              final requester =
                  (r['requesterName']?.toString() ?? '').trim().isEmpty
                  ? (r['requesterUid']?.toString() ?? 'User')
                  : r['requesterName'].toString().trim();
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF463C25).withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$requester wants to link you as a SafeGuard partner.',
                      style: AppTheme.bodyMedium.copyWith(fontSize: 13),
                    ),
                    SizedBox(height: UiScale.s(8)),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: id.isEmpty
                                ? null
                                : () => controller.respondToPartnerRequest(
                                    requestId: id,
                                    approve: true,
                                  ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF22C55E),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Accept'),
                          ),
                        ),
                        SizedBox(width: UiScale.s(10)),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: id.isEmpty
                                ? null
                                : () => controller.respondToPartnerRequest(
                                    requestId: id,
                                    approve: false,
                                  ),
                            child: const Text('Deny'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      );
    });
  }

  Future<void> _linkPartnerDialog(SafeGuardController controller) async {
    final queryController = TextEditingController();
    List<Map<String, dynamic>> results = const [];
    bool isSearching = false;
    String lastQuery = '';

    final selected = await Get.dialog<Map<String, dynamic>?>(
      AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: Text(
          'Link Partner',
          style: AppTheme.headingMedium.copyWith(fontSize: 18),
        ),
        content: StatefulBuilder(
          builder: (context, setStateDialog) {
            Future<void> runSearch(String raw) async {
              final q = raw.trim();
              setStateDialog(() {
                lastQuery = q;
              });
              if (q.length < 2) {
                setStateDialog(() {
                  results = const [];
                  isSearching = false;
                });
                return;
              }

              setStateDialog(() {
                isSearching = true;
              });
              final found = await controller.searchPartnerCandidates(q);
              if (lastQuery != q) return;
              setStateDialog(() {
                results = found;
                isSearching = false;
              });
            }

            final media = MediaQuery.of(context);
            final availableHeight =
                media.size.height - media.viewInsets.bottom - 180;
            final dialogHeight = availableHeight.clamp(220.0, 460.0);

            return SizedBox(
              width: 420,
              height: dialogHeight,
              child: Column(
                children: [
                  TextField(
                    controller: queryController,
                    keyboardType: TextInputType.emailAddress,
                    onChanged: runSearch,
                    decoration: const InputDecoration(
                      labelText: 'Search name or email',
                      hintText: 'Type at least 2 letters',
                    ),
                  ),
                  SizedBox(height: UiScale.s(12)),
                  Expanded(
                    child: isSearching
                        ? const Center(child: CircularProgressIndicator())
                        : (queryController.text.trim().length >= 2 &&
                              results.isEmpty)
                        ? Center(
                            child: Text(
                              'No users found.',
                              style: AppTheme.bodyMedium.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: results.length,
                            itemBuilder: (context, i) {
                              final u = results[i];
                              final name = (u['fullName'] ?? '')
                                  .toString()
                                  .trim();
                              final email = (u['email'] ?? '')
                                  .toString()
                                  .trim();
                              final uid = (u['uid'] ?? '').toString();
                              final title = name.isNotEmpty ? name : uid;
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  email.isEmpty ? uid : email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: ElevatedButton(
                                  onPressed: () => Get.back(result: u),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF8B5CF6),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Add'),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: null),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (selected == null) return;
    await controller.linkPartnerCandidate(selected);
  }

  Widget _approvedContactsCard(SafeGuardController controller) {
    return Obx(() {
      final isPartner = controller.isPartnerView.value;
      final contacts = controller.approvedContacts;
      final isLoading = controller.isLoadingApprovedContacts.value;

      return _glowCard(
        borderColor: const Color(0xAA8F7BFF),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.call, color: Color(0xFF22C55E), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Approved Contacts (Emergency)',
                    style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (!isPartner)
                  TextButton(
                    onPressed: () => Get.toNamed(AppRoutes.emergency),
                    child: const Text('Manage'),
                  ),
              ],
            ),
            SizedBox(height: UiScale.s(8)),
            if (isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (contacts.isEmpty)
              Text(
                'No approved contacts yet. Add them in Emergency.',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              )
            else
              ...contacts.map((c) => _approvedContactTile(c)),
          ],
        ),
      );
    });
  }

  Widget _approvedContactTile(EmergencyContact c) {
    final name = c.name;
    final phone = c.phoneNumber;
    final role = c.customLabel.trim().isNotEmpty
        ? c.customLabel.trim()
        : _inferContactRole(name);
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF463C25).withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF00B4FF), Color(0xFF7C3AED)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  role,
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (phone.trim().isNotEmpty)
            GestureDetector(
              onTap: () => _callPhone(phone),
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFF22C55E),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.call, color: Colors.white, size: 20),
              ),
            ),
        ],
      ),
    );
  }

  String _inferContactRole(String name) {
    final start = name.lastIndexOf('(');
    final end = name.lastIndexOf(')');
    if (start != -1 && end != -1 && end > start + 1) {
      return name.substring(start + 1, end).trim();
    }
    return 'Emergency contact';
  }

  Future<void> _callPhone(String phone) async {
    final p = phone.trim();
    if (p.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: p);
    await launchUrl(uri);
  }

  Widget _overrideCard(SafeGuardController controller) {
    return Obx(() {
      final pending = controller.effectivePendingOverride;
      final remaining = controller.overrideCountdown.value;

      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFFF3B30).withValues(alpha: 0.55),
            width: 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: const Color(0xFFFF3B30),
                  size: UiScale.s(22),
                ),
                SizedBox(width: UiScale.s(10)),
                Text(
                  'Emergency Override',
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            SizedBox(height: UiScale.s(12)),
            if (pending == null) ...[
              Text(
                'Request temporary access to restricted content. Your accountability partner will be notified immediately.',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              SizedBox(height: UiScale.s(14)),
              _dangerWideButton(
                label: 'Request Emergency Access',
                onTap: () => _requestOverrideDialog(controller),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF463C25).withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.schedule,
                      color: Color(0xFFFBBF24),
                      size: 30,
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          remaining > Duration.zero
                              ? 'Waiting Period Active'
                              : 'Waiting Period Complete',
                          style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _formatDuration(remaining),
                          style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                            color: const Color(0xFFFBBF24),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: UiScale.s(14)),
              Text(
                remaining > Duration.zero
                    ? 'Your accountability partner has been notified.'
                    : 'Waiting is complete. If your partner hasn’t approved, submit a new request.',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              SizedBox(height: UiScale.s(14)),
              Center(
                child: _neutralButton(
                  label: remaining > Duration.zero
                      ? 'Cancel Request'
                      : 'Dismiss',
                  onTap: () {
                    if (remaining > Duration.zero) {
                      controller.cancelOverride(pending.id);
                    } else {
                      controller.dismissOverrideUi();
                    }
                  },
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  Future<void> _requestOverrideDialog(SafeGuardController controller) async {
    final reasonController = TextEditingController();
    final ok = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Emergency Override',
          style: AppTheme.headingMedium.copyWith(fontSize: 18),
        ),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(labelText: 'Reason (optional)'),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Request'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await controller.requestOverride(reason: reasonController.text.trim());
  }

  Widget _pendingOverridesCard(SafeGuardController controller) {
    return Obx(() {
      final pending = controller.overrideRequests
          .where((r) => r.status == 'pending')
          .toList();
      if (pending.isEmpty) {
        return _glowCard(
          borderColor: const Color(0xAA8F7BFF),
          child: Text(
            'No pending override requests.',
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
          ),
        );
      }
      final r = pending.first;
      return _glowCard(
        borderColor: const Color(0xAA8F7BFF),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pending Override Request',
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            if (r.reason.isNotEmpty) ...[
              SizedBox(height: UiScale.s(6)),
              Text(
                r.reason,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
            SizedBox(height: UiScale.s(10)),
            Row(
              children: [
                Expanded(
                  child: _primaryButton(
                    label: 'Approve',
                    onTap: () => controller.approveOrDenyOverride(
                      requestId: r.id,
                      approve: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _dangerButton(
                    label: 'Deny',
                    onTap: () => controller.approveOrDenyOverride(
                      requestId: r.id,
                      approve: false,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _activityCard(SafeGuardController controller) {
    return Obx(() {
      final items = controller.recentActivity;
      return _glowCard(
        borderColor: const Color(0xAA8F7BFF),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Activity',
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            SizedBox(height: UiScale.s(10)),
            if (items.isEmpty)
              Text(
                'No events yet.',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              )
            else
              ...items.take(8).map((e) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _severityColor(e.severity),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          e.action,
                          style: AppTheme.bodyMedium.copyWith(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      );
    });
  }

  Color _severityColor(String s) {
    switch (s) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.yellow;
      default:
        return Colors.green;
    }
  }

  Widget _primaryButton({required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFB065FF), Color(0xFF47C8FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFAB90FF), width: 1),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dangerButton({required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFD03353), Color(0xFFFF4E63)],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFF8F9B), width: 1),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final total = d.inSeconds;
    final mm = (total ~/ 60).toString().padLeft(2, '0');
    final ss = (total % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  Widget _dangerWideButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFD03353), Color(0xFFFF4E63)],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFF8F9B), width: 1),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }

  Widget _neutralButton({required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF463C25).withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          label,
          style: AppTheme.bodyMedium.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _glowCard({
    required Widget child,
    required Color borderColor,
    Color glowColor = const Color(0x55459FFF),
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x77221745), Color(0x55110D2E), Color(0x66130A31)],
        ),
        border: Border.all(color: borderColor, width: 1.15),
        boxShadow: [
          BoxShadow(
            color: glowColor,
            blurRadius: 16,
            spreadRadius: -6,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _neonSwitch({
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    final borderColor = value
        ? const Color(0xFF52C4FF)
        : const Color(0xFFDCE8FF);
    return GestureDetector(
      onTap: enabled ? () => onChanged(!value) : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 170),
        opacity: enabled ? 1 : 0.45,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: UiScale.s(62),
          height: UiScale.s(32),
          padding: EdgeInsets.symmetric(horizontal: UiScale.s(4)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: value
                ? const LinearGradient(
                    colors: [Color(0x664D2B7A), Color(0x333A286E)],
                  )
                : const LinearGradient(
                    colors: [Color(0x30191A3C), Color(0x1A171632)],
                  ),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: (value ? const Color(0xFF4EC5FF) : borderColor)
                    .withValues(alpha: 0.42),
                blurRadius: 12,
                spreadRadius: -3,
              ),
            ],
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: UiScale.s(20),
              height: UiScale.s(20),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: value
                    ? const LinearGradient(
                        colors: [Color(0xFFCD79FF), Color(0xFF7AE5FF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : const LinearGradient(
                        colors: [Color(0xFFFFFFFF), Color(0xFFF3F3F3)],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ignore: unused_element
  Future<void> _showAndroidDnsHelp(SafeGuardController controller) async {
    final ctx = Get.context;
    if (ctx == null) return;
    const providers = [
      (
        name: 'Cloudflare Family',
        hostname: 'family.cloudflare-dns.com',
        note: 'Free, simple family filter',
      ),
      (
        name: 'AdGuard Family',
        hostname: 'family.adguard-dns.com',
        note: 'Blocks adult content + often blocks ads',
      ),
      (
        name: 'CleanBrowsing Family',
        hostname: 'family-filter-dns.cleanbrowsing.org',
        note: 'Family filter',
      ),
    ];
    await Get.dialog<void>(
      AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Adult Content Filtering (Android)',
          style: AppTheme.headingMedium.copyWith(fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Android cannot reliably block adult websites system-wide without using Private DNS (DNS-over-TLS) or a VPN/content filter.',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Pick one DNS provider hostname (tap to copy):',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            ...providers.map(
              (p) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF463C25).withValues(alpha: 0.5),
                  ),
                ),
                child: ListTile(
                  title: Text(
                    p.name,
                    style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '${p.hostname}\n${p.note}',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textSecondary,
                      fontSize: 12.5,
                      height: 1.25,
                    ),
                  ),
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: p.hostname));
                    Get.snackbar(
                      'Copied',
                      p.hostname,
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: AppTheme.cardColor,
                      colorText: AppTheme.textPrimary,
                      duration: const Duration(seconds: 2),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'After copying, open Private DNS settings and paste it into “Private DNS provider hostname”.',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Close')),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              final ok = await controller.openAndroidPrivateDnsSettings();
              if (!ok) {
                Get.snackbar(
                  'Could not open settings',
                  'Please open Android Settings ? Network & internet ? Private DNS.',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: AppTheme.cardColor,
                  colorText: AppTheme.textPrimary,
                  duration: const Duration(seconds: 3),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAndroidAccessibilityPrompt(
    SafeGuardController controller,
  ) async {
    final ctx = Get.context;
    if (ctx == null) return;
    await Get.dialog<void>(
      AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Enable SafeGuard Blocker',
          style: AppTheme.headingMedium.copyWith(fontSize: 18),
        ),
        content: Text(
          'SoberSynq uses Accessibility to detect when selected blocked apps are opened and immediately return you to Home to support your SafeGuard plan.\n\n'
          'We do not read or collect screen text/content for this feature.\n\n'
          'This permission is optional and can be turned off anytime in Settings.\n\n'
          'Tap Open Settings, then enable "Sober Synq SafeGuard".',
          style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Not now')),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              await controller.openAndroidAccessibilitySettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  Future<bool> _showAccessibilityDisclosureBeforeEnable() async {
    final result = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Accessibility Disclosure',
          style: AppTheme.headingMedium.copyWith(fontSize: 18),
        ),
        content: Text(
          'SoberSynq uses Accessibility to detect when selected blocked apps are opened and immediately return you to Home to support your SafeGuard plan.\n\n'
          'We do not read or collect screen text/content for this feature.\n\n'
          'This permission is optional and can be turned off anytime in Settings.',
          style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Continue'),
          ),
        ],
      ),
      barrierDismissible: true,
    );
    return result == true;
  }
}
