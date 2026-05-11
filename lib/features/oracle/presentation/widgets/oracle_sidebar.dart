import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/config_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/oracle_controller.dart';

class OracleSidebar extends StatefulWidget {
  final OracleController controller;
  final Future<void> Function()? onCreateNewChat;

  const OracleSidebar({
    super.key,
    required this.controller,
    this.onCreateNewChat,
  });

  @override
  State<OracleSidebar> createState() => _OracleSidebarState();
}

class _OracleSidebarState extends State<OracleSidebar> {
  bool _settingsExpanded = true;

  OracleController get controller => widget.controller;
  Future<void> Function()? get onCreateNewChat => widget.onCreateNewChat;

  @override
  Widget build(BuildContext context) {
    final config = Get.find<ConfigService>();
    return Drawer(
      child: SafeArea(
        child: Container(
          color: AppTheme.backgroundColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 12),
              _buildNewChatButton(context),
              const SizedBox(height: 12),
              _buildSettingsCard(context, config),
              const SizedBox(height: 12),
              Expanded(
                child: Obx(() {
                  final sessions = controller.filteredSessions;
                  if (sessions.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: sessions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final session = sessions[index];
                      final isActive =
                          session.id == controller.activeSessionId.value;
                      final title = session.title.trim().isNotEmpty
                          ? session.title.trim()
                          : 'New chat';
                      final preview =
                          session.lastMessagePreview.trim().isNotEmpty
                          ? session.lastMessagePreview.trim()
                          : 'No messages yet';
                      final updatedAt = controller.formatSessionUpdatedAt(
                        session.updatedAt,
                      );

                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          Navigator.of(context).pop();
                          controller.selectSession(session.id);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppTheme.buttonColor.withOpacity(0.2)
                                : AppTheme.surfaceColor.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isActive
                                  ? AppTheme.buttonColor
                                  : AppTheme.surfaceColor.withOpacity(0.6),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            title,
                                            style: AppTheme.headingMedium
                                                .copyWith(
                                                  fontSize: 16,
                                                  color: AppTheme.textPrimary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          updatedAt,
                                          style: AppTheme.caption.copyWith(
                                            color: AppTheme.textSecondary,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      preview,
                                      style: AppTheme.bodyMedium.copyWith(
                                        color: AppTheme.textSecondary,
                                        fontSize: 13,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppTheme.textSecondary,
                                  size: 20,
                                ),
                                onPressed: () => _confirmDeleteSession(
                                  context,
                                  session.id,
                                  title,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsCard(BuildContext context, ConfigService config) {
    const toneOptions = <String>['clinical', 'direct'];

    String toneLabelFor(String v) =>
        v == 'direct' ? 'Direct Mode' : 'Clinical Mode';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor.withOpacity(0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header (always visible, tap to toggle) ──────────────────────
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () =>
                  setState(() => _settingsExpanded = !_settingsExpanded),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.settings_outlined,
                      color: AppTheme.textPrimary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Celion settings',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _settingsExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppTheme.textSecondary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // ── Collapsible content ──────────────────────────────────────────
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              child: _settingsExpanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Divider(height: 1, thickness: 0.5),
                          const SizedBox(height: 10),
                          Text(
                            'Voice',
                            style: AppTheme.caption.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Obx(() {
                            final isMale = config.ttsVoice.value != 'shimmer';
                            return Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => config.saveTtsVoice('onyx'),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isMale
                                            ? const Color(
                                                0xFF7C4DFF,
                                              ).withValues(alpha: 0.25)
                                            : Colors.transparent,
                                        borderRadius:
                                            const BorderRadius.horizontal(
                                              left: Radius.circular(8),
                                            ),
                                        border: Border.all(
                                          color: isMale
                                              ? const Color(0xFF7C4DFF)
                                              : Colors.white.withValues(
                                                  alpha: 0.15,
                                                ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.man_rounded,
                                            size: 16,
                                            color: isMale
                                                ? const Color(0xFFD3DAF6)
                                                : AppTheme.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Male',
                                            style: AppTheme.caption.copyWith(
                                              color: isMale
                                                  ? const Color(0xFFD3DAF6)
                                                  : AppTheme.textSecondary,
                                              fontWeight: isMale
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => config.saveTtsVoice('shimmer'),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: !isMale
                                            ? const Color(
                                                0xFF7C4DFF,
                                              ).withValues(alpha: 0.25)
                                            : Colors.transparent,
                                        borderRadius:
                                            const BorderRadius.horizontal(
                                              right: Radius.circular(8),
                                            ),
                                        border: Border.all(
                                          color: !isMale
                                              ? const Color(0xFF7C4DFF)
                                              : Colors.white.withValues(
                                                  alpha: 0.15,
                                                ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.woman_rounded,
                                            size: 16,
                                            color: !isMale
                                                ? const Color(0xFFD3DAF6)
                                                : AppTheme.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Female',
                                            style: AppTheme.caption.copyWith(
                                              color: !isMale
                                                  ? const Color(0xFFD3DAF6)
                                                  : AppTheme.textSecondary,
                                              fontWeight: !isMale
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                          const SizedBox(height: 8),
                          Obx(
                            () => SwitchListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Auto speak responses'),
                              subtitle: const Text(
                                'Automatically play Celion replies when they arrive.',
                              ),
                              value: config.ttsAutoplay.value,
                              activeColor: AppTheme.buttonColor,
                              onChanged: (val) => config.saveTtsAutoplay(val),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Obx(
                            () => SwitchListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Passive Voice Monitoring'),
                              subtitle: const Text(
                                'Off by default. Requires explicit consent.',
                              ),
                              value: config.passiveVoiceMonitoringEnabled.value,
                              activeColor: AppTheme.buttonColor,
                              onChanged: (val) async {
                                if (!val) {
                                  await config
                                      .savePassiveVoiceMonitoringEnabled(false);
                                  return;
                                }
                                final accepted =
                                    await _showPassiveMonitoringConsent(
                                      context,
                                    );
                                if (accepted == true) {
                                  await config
                                      .savePassiveVoiceMonitoringConsentAccepted(
                                        true,
                                      );
                                  await config
                                      .savePassiveVoiceMonitoringEnabled(true);
                                } else {
                                  await config
                                      .savePassiveVoiceMonitoringEnabled(false);
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tone',
                            style: AppTheme.caption.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Obx(
                            () => DropdownButtonFormField<String>(
                              value:
                                  toneOptions.contains(
                                    config.celionToneMode.value,
                                  )
                                  ? config.celionToneMode.value
                                  : 'clinical',
                              items: toneOptions
                                  .map(
                                    (mode) => DropdownMenuItem<String>(
                                      value: mode,
                                      child: Text(toneLabelFor(mode)),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  config.saveCelionToneMode(val);
                                }
                              },
                              dropdownColor: AppTheme.surfaceColor,
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Obx(
                            () => Text(
                              config.celionToneMode.value == 'direct'
                                  ? 'Direct Mode uses blunt, real-talk phrasing. Crisis responses stay clinical.'
                                  : 'Clinical Mode uses calm, professional language.',
                              style: AppTheme.caption.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showPassiveMonitoringConsent(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title: const Text('Passive Voice Monitoring Consent'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Before you turn this on, please read this carefully.',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 12),
                  Text('What it listens for (examples):'),
                  SizedBox(height: 6),
                  Text('- \"fuck it\"'),
                  Text('- \"I\'m going to use\"'),
                  Text('- \"I\'m going to drink\"'),
                  Text('- \"I can\'t do this\"'),
                  SizedBox(height: 12),
                  Text('What it does NOT do:'),
                  SizedBox(height: 6),
                  Text('- It does NOT record or save your audio.'),
                  Text('- It does NOT upload full conversations.'),
                  SizedBox(height: 12),
                  Text('Control:'),
                  SizedBox(height: 6),
                  Text('- You can disable this anytime in settings.'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.buttonColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('I Agree'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Celion Chats',
            style: AppTheme.headingMedium.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            onChanged: controller.setSessionSearchQuery,
            decoration: InputDecoration(
              hintText: 'Search conversations',
              prefixIcon: const Icon(
                Icons.search,
                color: AppTheme.textSecondary,
                size: 20,
              ),
              filled: true,
              fillColor: AppTheme.surfaceColor.withOpacity(0.6),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppTheme.accentPurple,
                  width: 1.5,
                ),
              ),
            ),
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildNewChatButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Obx(() {
        final creating = controller.isCreatingSession.value;
        return IgnorePointer(
          ignoring: creating,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: creating ? 0.5 : 1,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                FocusScope.of(context).unfocus();
                Navigator.of(context).pop();
                if (onCreateNewChat != null) {
                  await onCreateNewChat!();
                } else {
                  await controller.startNewChat();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.buttonColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.buttonColor.withOpacity(0.5),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.add_circle_outline,
                      color: AppTheme.textPrimary,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      creating ? 'Creating...' : 'New chat',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (creating)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppTheme.textPrimary,
                          ),
                        ),
                      )
                    else
                      const Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: AppTheme.textSecondary,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.auto_stories_outlined,
              color: AppTheme.textSecondary.withOpacity(0.7),
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(
              'No saved chats yet',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteSession(
    BuildContext context,
    String sessionId,
    String title,
  ) {
    Get.defaultDialog(
      title: 'Delete chat?',
      middleText:
          'Remove "$title" from your history? This action cannot be undone.',
      textCancel: 'Cancel',
      textConfirm: 'Delete',
      confirmTextColor: Colors.white,
      buttonColor: AppTheme.buttonColor,
      onConfirm: () {
        Get.back();
        controller.deleteSession(sessionId);
      },
    );
  }
}
