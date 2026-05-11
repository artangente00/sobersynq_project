// lib/features/celion_chat/presentation/pages/celion_chat_screen.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/models/celion_models.dart';
import '../../../../core/services/config_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/grok_ai_consent_dialog.dart';
import '../controllers/celion_chat_controller.dart';
import '../widgets/crisis_banner.dart';
import '../widgets/message_bubble.dart';
import '../widgets/mode_pill.dart';
import '../widgets/typing_indicator.dart';

class CelionChatScreen extends StatefulWidget {
  const CelionChatScreen({super.key});

  @override
  State<CelionChatScreen> createState() => _CelionChatScreenState();
}

class _CelionChatScreenState extends State<CelionChatScreen> {
  late final CelionChatController _controller;
  final _scrollController = ScrollController();
  final _textController = TextEditingController();
  final _focusNode = FocusNode();
  Worker? _messagesWorker;

  @override
  void initState() {
    super.initState();
    debugPrint('[CelionChatScreen] initState START');
    _controller = Get.put(CelionChatController());
    debugPrint('[CelionChatScreen] CelionChatController put: ${Get.isRegistered<CelionChatController>()}');
    _messagesWorker = ever(_controller.messages, (_) => _scrollToBottom());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('[CelionChatScreen] postFrameCallback fired');
      _maybeShowGrokConsent();
    });
  }

  void _maybeShowGrokConsent() {
    debugPrint('[GrokConsent] _maybeShowGrokConsent called');

    void showConsentDialog() {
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
    _messagesWorker?.dispose();
    _scrollController.dispose();
    _textController.dispose();
    _focusNode.dispose();
    Get.delete<CelionChatController>();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSend() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    _controller.sendMessage(text);
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('[CelionChatScreen] BUILD CALLED');
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Error banner
          Obx(() {
            final err = _controller.error.value;
            if (err == null) return const SizedBox.shrink();
            return _ErrorBanner(
              message: err,
              onDismiss: _controller.clearError,
            );
          }),

          // Message list
          Expanded(
            child: Obx(() {
              final msgs = _controller.messages;
              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                itemCount: msgs.length,
                itemBuilder: (_, i) {
                  final msg = msgs[i];
                  final showAvatar = msg.role == MessageRole.celion &&
                      (i == 0 || msgs[i - 1].role != MessageRole.celion);
                  return MessageBubble(message: msg, showAvatar: showAvatar);
                },
              );
            }),
          ),

          // Typing indicator
          Obx(() {
            if (!_controller.isLoading.value) return const SizedBox.shrink();
            return const TypingIndicator();
          }),

          // Crisis banner
          Obx(() => CrisisBanner(level: _controller.crisisLevel.value)),

          // Input bar
          _InputBar(
            textController: _textController,
            focusNode: _focusNode,
            controller: _controller,
            onSend: _handleSend,
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.backgroundColor,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
        onPressed: () => Get.back(),
      ),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppTheme.primaryPurple, AppTheme.accentPurple],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Center(
              child: Text(
                'C',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Celion',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Recovery Companion',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.mic_none_rounded,
              color: AppTheme.accentPurple, size: 22),
          onPressed: () => Get.toNamed('/voice-mode'),
          tooltip: 'Voice mode',
        ),
        Obx(() => ModePill(
              activeMode: _controller.activeMode.value,
              onModeChanged: _controller.setMode,
            )),
        const SizedBox(width: 12),
      ],
    );
  }
}

// ─── Input Bar ─────────────────────────────────────────────────────────────
class _InputBar extends StatelessWidget {
  final TextEditingController textController;
  final FocusNode focusNode;
  final CelionChatController controller;
  final VoidCallback onSend;

  const _InputBar({
    required this.textController,
    required this.focusNode,
    required this.controller,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final loading = controller.isLoading.value;
      final isLocked = controller.isLimitReached.value;

      return Container(
        padding: EdgeInsets.fromLTRB(
          12,
          8,
          12,
          MediaQuery.of(context).viewInsets.bottom + 12,
        ),
        color: AppTheme.backgroundColor,
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isLocked
                        ? Colors.white.withOpacity(0.06)
                        : Colors.white12,
                  ),
                ),
                child: TextField(
                  controller: textController,
                  focusNode: focusNode,
                  enabled: !isLocked,
                  style: TextStyle(
                    color: isLocked
                        ? AppTheme.textSecondary
                        : AppTheme.textPrimary,
                    fontSize: 15,
                  ),
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText:
                        isLocked ? 'Chat limit reached.' : 'Talk to Celion…',
                    hintStyle: TextStyle(color: AppTheme.textSecondary),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    border: InputBorder.none,
                  ),
                  onSubmitted: isLocked ? null : (_) => onSend(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: isLocked
                  ? controller.showLimitModal
                  : (loading ? null : onSend),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: !isLocked && !loading
                      ? LinearGradient(
                          colors: [
                            AppTheme.primaryPurple,
                            AppTheme.accentPurple,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isLocked || loading ? Colors.white12 : null,
                ),
                child: isLocked
                    ? const Icon(Icons.lock_outline,
                        color: Colors.white38, size: 20)
                    : loading
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white54,
                            ),
                          )
                        : const Icon(Icons.send_rounded,
                            color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ─── Error Banner ──────────────────────────────────────────────────────────
class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _ErrorBanner({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.red.shade900.withOpacity(0.8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.white70, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          GestureDetector(
            onTap: onDismiss,
            child: const Icon(Icons.close, color: Colors.white54, size: 16),
          ),
        ],
      ),
    );
  }
}
