import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../routes/app_routes.dart';
import '../../../../core/services/config_service.dart';
import '../../../../core/widgets/grok_ai_consent_dialog.dart';
import '../../../emergency/presentation/controllers/emergency_controller.dart';
import '../controllers/oracle_controller.dart';
import '../widgets/chat_message_widget.dart';
import '../widgets/oracle_typing_indicator.dart';
import '../widgets/oracle_sidebar.dart';
import 'voice_session_page.dart';
import 'sos_support_page.dart';
// ✅ NEW: Import subscription manager
import '../../../subscription/services/subscription_manager.dart';

class OraclePage extends StatefulWidget {
  const OraclePage({super.key});

  @override
  State<OraclePage> createState() => _OraclePageState();
}

class _OraclePageState extends State<OraclePage> {
  static const String _oracleName = 'Celion';
  static const List<String> _stableTopicIcons = [
    'assets/icons/oracle_crops/topic_grid_01.png',
    'assets/icons/oracle_crops/topic_grid_02.png',
    'assets/icons/oracle_crops/topic_grid_03.png',
    'assets/icons/oracle_crops/topic_grid_04.png',
    'assets/icons/oracle_crops/topic_grid_05.png',
    'assets/icons/oracle_crops/topic_grid_06.png',
    'assets/icons/oracle_crops/topic_grid_08.png',
  ];

  late final OracleController controller;
  final FocusNode _composerFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  Worker? _composerResetWorker;
  Worker? _messagesWorker;
  Worker? _loadingWorker;
  bool _grokConsentDialogShown = false;

  @override
  void initState() {
    super.initState();
    debugPrint('[OraclePage] initState START');
    controller = Get.put(OracleController());
    controller.prepareFreshChatForEntry();
    controller.setOracleViewActive(true);

    WidgetsBinding.instance.addPostFrameCallback((_) => _unfocusKeyboard());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('[OraclePage] postFrameCallback for consent');
      _maybeShowGrokConsent();
    });

    _composerResetWorker = ever<int>(
      controller.composerResetSignal,
      (_) => _scrollToBottom(),
    );

    _messagesWorker = ever<List<OracleMessage>>(controller.messages, (_) {
      _scrollToBottom();
      _recomputeCrisisFlag();
    });

    _loadingWorker = ever<bool>(controller.isLoading, (_) => _scrollToBottom());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });
  }

  void _maybeShowGrokConsent() {
    debugPrint('[GrokConsent] _maybeShowGrokConsent called');

    void showConsentDialog() {
      if (_grokConsentDialogShown) {
        debugPrint('[GrokConsent] Dialog already shown, skipping');
        return;
      }
      debugPrint('[GrokConsent] showConsentDialog called, mounted=$mounted');
      if (!mounted) {
        debugPrint('[GrokConsent] Widget not mounted, skipping');
        return;
      }
      try {
        if (!Get.isRegistered<ConfigService>()) {
          debugPrint('[GrokConsent] ConfigService not registered yet');
          return;
        }
        final config = Get.find<ConfigService>();
        debugPrint('[GrokConsent] grokConsentDoNotShow=${config.grokConsentDoNotShow.value}');
        if (config.grokConsentDoNotShow.value) {
          debugPrint('[GrokConsent] User previously opted to not show again');
          return;
        }
        debugPrint('[GrokConsent] About to show dialog...');
        _grokConsentDialogShown = true;
        showDialog(
          context: context,
          barrierDismissible: false,
          barrierColor: Colors.black87,
          useRootNavigator: true,
          builder: (_) => const GrokAiConsentDialog(),
        ).then((value) {
          debugPrint('[GrokConsent] Dialog closed with value: $value');
        }).catchError((e) {
          debugPrint('[GrokConsent] Dialog error: $e');
        });
        debugPrint('[GrokConsent] showDialog called');
      } catch (e) {
        debugPrint('[GrokConsent] Error: $e');
      }
    }

    // Try immediately, and schedule retries if needed.
    showConsentDialog();
    Future.delayed(const Duration(milliseconds: 500), () { if (mounted) showConsentDialog(); });
    Future.delayed(const Duration(milliseconds: 1500), () { if (mounted) showConsentDialog(); });
    Future.delayed(const Duration(milliseconds: 3000), () { if (mounted) showConsentDialog(); });
  }

  @override
  void dispose() {
    controller.stopOracleVoice();
    controller.setOracleViewActive(false);
    _composerResetWorker?.dispose();
    _messagesWorker?.dispose();
    _loadingWorker?.dispose();
    _composerFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _dismissKeyboard() {
    if (_composerFocusNode.hasFocus) {
      _composerFocusNode.unfocus();
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  void _unfocusKeyboard() {
    _composerFocusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    final target = _scrollController.position.maxScrollExtent;
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  void _recomputeCrisisFlag() {
    controller.recomputeCrisisFlag();
  }

  Future<void> _openVoiceSession() async {
    await controller.enableVoiceMode(autoStart: false);
    Get.to(() => const VoiceSessionPage());
  }

  Future<void> _handleStartNewChat() async {
    if (controller.isCreatingSession.value) return;
    _dismissKeyboard();
    await controller.startNewChat();
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.backgroundColor,
      drawer: OracleSidebar(
        controller: controller,
        onCreateNewChat: _handleStartNewChat,
      ),
      body: MediaQuery(
        data: UiScale.enforceStableMediaQuery(MediaQuery.of(context)),
        child: Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage(
                'assets/icons/ChatGPT Image Mar 3, 2026, 10_51_46 AM.png',
              ),
              fit: BoxFit.cover,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildKeyWarningBanner(),
                _buildHeader(context),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        child: Column(
                          children: [
                            _buildOracleIntroduction(),
                            _buildSuggestedTopics(),
                            _buildChatMessages(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                _buildInputBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeyWarningBanner() => const SizedBox.shrink();

  List<Widget> _buildCrisisActionsList() {
    if (!controller.showCrisisActions.value) return [];

    final emergencyController = Get.isRegistered<EmergencyController>()
        ? Get.find<EmergencyController>()
        : Get.put(EmergencyController(), permanent: false);

    final firstContact = emergencyController.selectedContacts.isNotEmpty
        ? emergencyController.selectedContacts.first
        : null;

    final contactLabel = firstContact != null
        ? 'Call ${firstContact.name}'
        : 'Call Emergency Contact';

    final contactNumber = firstContact?.phoneNumber;

    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildActionButton(
              icon: Icons.phone_in_talk,
              label: 'Crisis Hotline: 988',
              onTap: () => _dialNumber('988'),
            ),
            const SizedBox(height: 8),
            _buildActionButton(
              icon: Icons.local_police,
              label: 'Emergency: 911',
              onTap: () => _dialNumber('911'),
            ),
            const SizedBox(height: 8),
            _buildActionButton(
              icon: Icons.group,
              label: contactLabel,
              onTap: contactNumber != null
                  ? () => _dialNumber(contactNumber)
                  : _openEmergencySupport,
            ),
          ],
        ),
      ),
    ];
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(UiScale.s(14)),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: UiScale.s(16),
            vertical: UiScale.s(14),
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF120C2C),
            borderRadius: BorderRadius.circular(UiScale.s(14)),
            border: Border.all(color: const Color(0xFF544089), width: 1),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: UiScale.s(20)),
              SizedBox(width: UiScale.s(12)),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: UiScale.s(14),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _dialNumber(String number) async {
    final sanitized = number.replaceAll(RegExp(r'\s+'), '');
    final uri = Uri(scheme: 'tel', path: sanitized);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      if (!launched) {
        _showDialerFallback(number);
      }
    } catch (_) {
      _showDialerFallback(number);
    }
  }

  void _showDialerFallback(String number) {
    Get.snackbar(
      'Call Failed',
      'Unable to open dialer. Please call $number manually.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFFFF9800),
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }

  void _openEmergencySupport() {
    Get.toNamed(AppRoutes.emergency);
  }

  Widget _buildHeader(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final isSmall = c.maxWidth < 390;
        final iconBox = isSmall ? UiScale.s(38) : UiScale.s(42);
        final gap = isSmall ? UiScale.s(6) : UiScale.s(8);
        final titleFont = isSmall ? UiScale.s(15) : UiScale.s(17);
        final statusFont = isSmall ? UiScale.s(11.5) : UiScale.s(13);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            UiScale.s(12),
            UiScale.s(10),
            UiScale.s(12),
            UiScale.s(6),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _headerSpriteButton(
                onTap: () => _scaffoldKey.currentState?.openDrawer(),
                size: iconBox,
                sourceAsset: 'assets/icons/oracle_crops/menu_tight.png',
              ),
              SizedBox(width: gap),
              _headerSpriteButton(
                onTap: () => Get.to(() => const SosSupportPage()),
                size: iconBox,
                sourceAsset: 'assets/icons/oracle_crops/sos_tight.png',
              ),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _oracleName,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: titleFont,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: UiScale.s(4)),
                    Obx(() {
                      final connected = controller.isOpenAiConnected.value;
                      final isLimited = controller.isLimitReached.value;
                      String statusText;
                      Color dotColor;
                      Color textColor;

                      if (Get.isRegistered<SubscriptionManager>()) {
                        final sub = Get.find<SubscriptionManager>()
                            .currentSubscription
                            .value;
                        final remaining = sub.remainingCelionUses;
                        final hasUnlimited = sub.features.hasUnlimitedCelion;
                        statusText = hasUnlimited
                            ? 'Unlimited'
                            : remaining > 0
                                ? '$remaining left today'
                                : 'Limit reached';
                        dotColor = isLimited
                            ? const Color(0xFFFF9800)
                            : connected
                                ? const Color(0xFF62F29B)
                                : const Color(0xFFFFB020);
                        textColor = isLimited
                            ? const Color(0xFFFF9800)
                            : const Color(0xFF9CA3AF);
                      } else {
                        statusText = connected ? 'Connected' : 'Connecting...';
                        dotColor = connected
                            ? const Color(0xFF62F29B)
                            : const Color(0xFFFFB020);
                        textColor = const Color(0xFF9CA3AF);
                      }

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: UiScale.s(10),
                            height: UiScale.s(10),
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: dotColor.withValues(alpha: 0.55),
                                  blurRadius: UiScale.s(10),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: UiScale.s(8)),
                          Flexible(
                            child: Text(
                              statusText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor,
                                fontSize: statusFont,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
              SizedBox(width: gap),
              _headerSpriteButton(
                onTap: _openVoiceSession,
                size: iconBox,
                sourceAsset: 'assets/icons/oracle_crops/header_waveform.png',
              ),
              SizedBox(width: gap),
              Obx(() {
                final creating = controller.isCreatingSession.value;
                return _headerSpriteButton(
                  onTap: creating ? null : _handleStartNewChat,
                  size: iconBox,
                  sourceAsset: 'assets/icons/plus.png',
                  isDisabled: creating,
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _headerSpriteButton({
    required VoidCallback? onTap,
    required double size,
    String? sourceAsset,
    bool isDisabled = false,
  }) {
    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: Opacity(
        opacity: isDisabled ? 0.5 : 1,
        child: SizedBox(
          width: size,
          height: size,
          child: _spriteCircle(
            sourceAsset: sourceAsset!,
            size: size,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  Widget _spriteCircle({
    required String sourceAsset,
    double? size,
    Color borderColor = Colors.transparent,
    double opacity = 1,
    BoxFit fit = BoxFit.cover,
  }) {
    final iconSize = size ?? UiScale.s(44);
    return Opacity(
      opacity: opacity,
      child: Container(
        width: iconSize,
        height: iconSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: 0.5),
          image: DecorationImage(
            image: AssetImage(sourceAsset),
            fit: fit,
          ),
        ),
      ),
    );
  }

  Widget _spriteGlyph({required String sourceAsset, required double size}) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(sourceAsset),
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  String _topicIconByText(String text) {
    final t = text.toLowerCase();

    if (t.contains('sleep') || t.contains('night') || t.contains('rest')) {
      return _stableTopicIcons[6]; // moon
    }
    if (t.contains('hour') || t.contains('urgent') || t.contains('now')) {
      return _stableTopicIcons[0]; // stable fallback
    }
    if (t.contains('anxiety') || t.contains('calm') || t.contains('peace')) {
      return _stableTopicIcons[1]; // meditate
    }
    if (t.contains('unsafe') || t.contains('leave') || t.contains('escape')) {
      return _stableTopicIcons[3]; // planet
    }
    if (t.contains('shame') || t.contains('heartbreak') || t.contains('hurt')) {
      return _stableTopicIcons[4]; // person fallback
    }
    if (t.contains('alone') || t.contains('isolated') || t.contains('lonely')) {
      return _stableTopicIcons[4]; // seated person
    }
    if (t.contains('game') || t.contains('distract') || t.contains('bored')) {
      return _stableTopicIcons[5]; // controller
    }
    if (t.contains('using') ||
        t.contains('craving') ||
        t.contains('substance')) {
      return _stableTopicIcons[2]; // bottle
    }
    if (t.contains('idea') || t.contains('plan') || t.contains('think')) {
      return _stableTopicIcons[2]; // stable fallback
    }
    if (t.contains('done') || t.contains('complete') || t.contains('goal')) {
      return _stableTopicIcons[5]; // stable fallback
    }

    // Deterministic fallback from stable centered set only.
    final idx = text.hashCode.abs() % _stableTopicIcons.length;
    return _stableTopicIcons[idx];
  }

  Widget _suggestionIconByText(String text) {
    final asset = _topicIconByText(text);
    return _topicGlyph(sourceAsset: asset, size: UiScale.s(38));
  }

  Widget _topicGlyph({required String sourceAsset, required double size}) {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: SizedBox(
          width: UiScale.s(30),
          height: UiScale.s(30),
          child: Image.asset(
            sourceAsset,
            fit: BoxFit.contain,
            alignment: Alignment.center,
          ),
        ),
      ),
    );
  }

  Widget _emphasizedSuggestionText(String text) {
    String emphasis = '';
    final lower = text.toLowerCase();
    if (lower.contains('anxiety')) emphasis = 'anxiety';
    if (lower.contains('peaceful sleep')) emphasis = 'peaceful sleep';
    if (lower.contains('next hour')) emphasis = 'next hour';
    if (lower.contains('unsafe')) emphasis = 'unsafe';
    final baseStyle = TextStyle(
      color: const Color(0xFFD8DEF4),
      fontSize: UiScale.s(15),
      height: 1.3,
      fontWeight: FontWeight.w400,
    );
    if (emphasis.isEmpty) {
      return Text(
        text,
        style: baseStyle.copyWith(fontSize: UiScale.s(14.5)),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }
    final start = lower.indexOf(emphasis);
    if (start < 0) {
      return Text(
        text,
        style: baseStyle.copyWith(fontSize: UiScale.s(14.5)),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }
    final end = start + emphasis.length;
    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        children: [
          TextSpan(text: text.substring(0, start), style: baseStyle),
          TextSpan(
            text: text.substring(start, end),
            style: baseStyle.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(text: text.substring(end), style: baseStyle),
        ],
      ),
    );
  }

  Widget _buildOracleIntroduction() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: UiScale.s(16)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UiScale.s(22)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x66132252), Color(0x3321578F)],
        ),
        border: Border.all(color: const Color(0x33499CFF), width: 1),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(UiScale.s(22)),
            ),
            child: SizedBox(
              height: UiScale.s(78),
              width: double.infinity,
              child: Image.asset(
                'assets/icons/sacred logo.png',
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              UiScale.s(16),
              UiScale.s(8),
              UiScale.s(16),
              UiScale.s(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Sacred Guidance Awaits',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: UiScale.s(18),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: UiScale.s(6)),
                Text(
                  '$_oracleName, your Higher Self Oracle, is here to guide you with loving wisdom, clarity, and support.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFFB4BEDD),
                    fontSize: UiScale.s(12),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatMessages() {
    return Obx(() {
      final isLoading = controller.isLoading.value;
      final hasMessages = controller.messages.isNotEmpty;
      final crisisWidgets = _buildCrisisActionsList();
      final crisisAnchor = controller.crisisAnchorIndex.value;

      if (!hasMessages && !isLoading) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            UiScale.s(20),
            UiScale.s(18),
            UiScale.s(20),
            UiScale.s(28),
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0x00FF9955), Color(0xFFFF9955)],
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: UiScale.s(12)),
                child: Text(
                  "What's on your mind today?",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: UiScale.s(22),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF59A7FF), Color(0x0059A7FF)],
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ),
        );
      }

      final items = <Widget>[];
      final msgs = controller.messages;
      int? fallbackOracleIndex;

      for (var i = 0; i < msgs.length; i++) {
        final message = msgs[i];
        if (fallbackOracleIndex == null && message.isFromOracle) {
          fallbackOracleIndex = i;
        }
        // Skip the empty streaming placeholder — the typing indicator covers this state.
        if (message.isFromOracle && message.isPending && message.text.trim().isEmpty) {
          continue;
        }
        items.add(ChatMessageWidget(message: message, controller: controller));
        if (crisisAnchor != null &&
            i == crisisAnchor &&
            crisisWidgets.isNotEmpty) {
          items.addAll(crisisWidgets);
        }
      }

      if (crisisWidgets.isNotEmpty && crisisAnchor == null) {
        if (fallbackOracleIndex != null &&
            fallbackOracleIndex >= 0 &&
            fallbackOracleIndex < items.length) {
          items.insertAll(fallbackOracleIndex + 1, crisisWidgets);
        } else {
          items.addAll(crisisWidgets);
        }
      }

      if (isLoading) {
        items.add(const OracleTypingIndicator());
      }

      return Column(children: items);
    });
  }

  Widget _buildSuggestedTopics() {
    return Obx(() {
      final hasInput = controller.currentMessage.value.trim().isNotEmpty;
      final suggestions = controller.suggestedTopics;
      if (hasInput || suggestions.isEmpty) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(16),
          vertical: UiScale.s(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: UiScale.s(4)),
            Row(
              children: [
                _spriteGlyph(
                  sourceAsset: 'assets/icons/oracle_crops/sparkle.png',
                  size: UiScale.s(18),
                ),
                SizedBox(width: UiScale.s(8)),
                Text(
                  'Suggested Guidance Topics',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: UiScale.s(20),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            SizedBox(height: UiScale.s(10)),
            Column(
              children: suggestions.map((item) {
                final text = item['text'] ?? '';
                return _buildSuggestionChip(text: text);
              }).toList(),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSuggestionChip({required String text}) {
    return Padding(
      padding: EdgeInsets.only(bottom: UiScale.s(8)),
      child: GestureDetector(
        onTap: () {
          controller.applySuggestedTopic(text);
          _composerFocusNode.requestFocus();
        },
        child: Container(
          height: UiScale.s(62),
          padding: EdgeInsets.symmetric(horizontal: UiScale.s(12)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(UiScale.s(22)),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0x4D23335E), Color(0x3313385D)],
            ),
            border: Border.all(color: const Color(0x335FA3FF), width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0x99102963).withValues(alpha: 0.25),
                blurRadius: UiScale.s(18),
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: UiScale.s(44),
                  child: Center(child: _suggestionIconByText(text)),
                ),
                SizedBox(width: UiScale.s(12)),
                Expanded(child: _emphasizedSuggestionText(text)),
                SizedBox(width: UiScale.s(10)),
                _spriteCircle(
                  sourceAsset: 'assets/icons/oracle_crops/arrow_right.png',
                  size: UiScale.s(42),
                  borderColor: Colors.transparent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Obx(() {
      final isLocked = controller.isLimitReached.value;
      return Padding(
      padding: EdgeInsets.fromLTRB(
        UiScale.s(16),
        UiScale.s(6),
        UiScale.s(16),
        UiScale.s(16),
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(14),
          vertical: UiScale.s(8),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UiScale.s(30)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isLocked
                ? [const Color(0x331A1A2E), const Color(0x221A1A2E)]
                : [const Color(0x6633327D), const Color(0x33204077)],
          ),
          border: Border.all(
            color: isLocked
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0x665CB4FF),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xAA143469).withValues(alpha: 0.35),
              blurRadius: UiScale.s(20),
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller.messageController,
                focusNode: _composerFocusNode,
                enabled: !isLocked,
                minLines: 1,
                maxLines: 3,
                style: TextStyle(
                  color: isLocked ? Colors.white38 : Colors.white,
                  fontSize: UiScale.s(16),
                ),
                cursorColor: const Color(0xFF7FD4FF),
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: isLocked
                      ? 'Chat limit reached.'
                      : "Share what's in your heart",
                  hintStyle: TextStyle(
                    color: isLocked
                        ? Colors.white24
                        : const Color(0xFF969CC1),
                    fontSize: UiScale.s(16),
                  ),
                  isCollapsed: true,
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: UiScale.s(4),
                    vertical: UiScale.s(10),
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onTap: () => _composerFocusNode.requestFocus(),
                onChanged: (value) {
                  controller.currentMessage.value = value;
                  if (value.trim().isNotEmpty) {
                    controller.dismissSuggestedTopics();
                  }
                },
                onSubmitted: isLocked ? null : (_) => controller.sendMessage(),
                textInputAction: TextInputAction.send,
              ),
            ),
            SizedBox(width: UiScale.s(8)),
            Obx(() {
              final isDictating = controller.isDictating.value;
              return GestureDetector(
                onTap: isLocked
                    ? null
                    : () async {
                        if (isDictating) {
                          await controller.stopDictation();
                        } else {
                          await controller.startDictation();
                        }
                      },
                child: _spriteCircle(
                  sourceAsset: 'assets/icons/oracle_crops/mic.png',
                  size: UiScale.s(48),
                  opacity: isLocked ? 0.25 : (isDictating ? 1 : 0.8),
                  borderColor: Colors.transparent,
                ),
              );
            }),
            SizedBox(width: UiScale.s(8)),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (isLocked) {
                  controller.showLimitModal();
                } else {
                  controller.dismissSuggestedTopics();
                  controller.sendMessage();
                }
              },
              child: isLocked
                  ? Container(
                      width: UiScale.s(48),
                      height: UiScale.s(48),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                      child: const Icon(
                        Icons.lock_outline,
                        color: Colors.white38,
                        size: 20,
                      ),
                    )
                  : _spriteCircle(
                      sourceAsset: 'assets/icons/oracle_crops/send.png',
                      size: UiScale.s(48),
                      borderColor: Colors.transparent,
                    ),
            ),
          ],
        ),
      ),
    );
    });
  }
}