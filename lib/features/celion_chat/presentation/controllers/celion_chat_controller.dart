// lib/features/celion_chat/presentation/controllers/celion_chat_controller.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/models/celion_models.dart';
import '../../../../core/services/grok_service.dart';
import '../../../../features/subscription/models/subscription_models.dart';
import '../../../../features/subscription/services/subscription_manager.dart';
import '../../../../routes/app_routes.dart';

class CelionChatController extends GetxController {
  final GrokService _grokService;
  late final SubscriptionManager _subscriptionManager;

  CelionChatController() : _grokService = Get.find<GrokService>() {
    _subscriptionManager = Get.find<SubscriptionManager>();
  }

  // ─── Observable State ────────────────────────────────────────────────────
  final messages = <CelionMessage>[].obs;
  final isLoading = false.obs;
  final error = Rxn<String>();
  final crisisLevel = CrisisLevel.none.obs;
  final activeMode = CelionMode.defaultMode.obs;
  final isLimitReached = false.obs;

  Worker? _subscriptionWorker;

  // ─── ID Generation ────────────────────────────────────────────────────────
  int _idCounter = 0;
  String _newId() => '${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  // ─── Lifecycle ───────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _initLimitState();
    sendWelcomeMessage();
  }

  @override
  void onClose() {
    _subscriptionWorker?.dispose();
    super.onClose();
  }

  void _initLimitState() {
    final sub = _subscriptionManager.currentSubscription.value;
    isLimitReached.value =
        !sub.features.hasUnlimitedCelion && sub.remainingCelionUses <= 0;

    _subscriptionWorker = ever(
      _subscriptionManager.currentSubscription,
      (UserSubscription sub) {
        isLimitReached.value =
            !sub.features.hasUnlimitedCelion && sub.remainingCelionUses <= 0;
      },
    );
  }

  // ─── Welcome Message ─────────────────────────────────────────────────────
  void sendWelcomeMessage() {
    final welcome = switch (activeMode.value) {
      CelionMode.clinical =>
        "Hello. I'm Celion — a recovery-focused companion. I'll speak with clinical clarity and evidence-based guidance. What brings you here today?",
      CelionMode.direct =>
        "Hey. I'm Celion. No fluff — just real talk about recovery. What's going on?",
      _ =>
        "Hello, dear one. I'm Celion — here to walk with you through recovery, one moment at a time. What do you need support with right now?",
    };

    messages.add(CelionMessage(
      id: _newId(),
      content: welcome,
      role: MessageRole.celion,
      timestamp: DateTime.now(),
      mode: activeMode.value,
    ));
  }

  // ─── Send Message ────────────────────────────────────────────────────────
  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (isLoading.value) return; // prevent duplicate rapid taps

    // Hard stop: limit already reached
    if (isLimitReached.value) {
      showLimitModal();
      return;
    }

    // Consume one credit (also starts 5-hour window if first message)
    final canUse = await _subscriptionManager.useCelion();
    if (!canUse) {
      showLimitModal();
      return;
    }

    // Add user message
    messages.add(CelionMessage(
      id: _newId(),
      content: trimmed,
      role: MessageRole.user,
      timestamp: DateTime.now(),
      mode: activeMode.value,
    ));

    // Detect crisis level for UI banner
    crisisLevel.value = CelionGuardrails.detectCrisisLevel(trimmed);

    // Guard: off-topic
    if (CelionGuardrails.isOffTopic(trimmed)) {
      messages.add(CelionMessage(
        id: _newId(),
        content:
            "I'm Celion — I'm here specifically to support your recovery journey. That question falls outside what I'm built for, but if something's going on with you today, I'm here for that.",
        role: MessageRole.celion,
        timestamp: DateTime.now(),
        mode: activeMode.value,
      ));
      if (isLimitReached.value) {
        Future.delayed(const Duration(milliseconds: 600), showLimitModal);
      }
      return;
    }

    // Check API readiness
    if (!_grokService.isInitialized) {
      error.value = 'Celion is not configured yet. Please check your API key.';
      return;
    }

    isLoading.value = true;
    error.value = null;

    try {
      // Build conversation history for context (last 20 user/celion exchanges)
      final history = _buildConversationHistory();

      final response = await _grokService.getOracleResponse(
        userMessage: trimmed,
        userContext: 'Celion chat session',
        conversationHistory: history,
        isVoiceMode: false,
        toneMode: activeMode.value.toneMode,
        maxTokens: 400,
      );

      messages.add(CelionMessage(
        id: _newId(),
        content: response,
        role: MessageRole.celion,
        timestamp: DateTime.now(),
        mode: activeMode.value,
      ));

      // Show limit modal 600ms after delivering the last allowed response
      if (isLimitReached.value) {
        Future.delayed(const Duration(milliseconds: 600), showLimitModal);
      }
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      error.value = msg;
      messages.add(CelionMessage(
        id: _newId(),
        content:
            "I'm having trouble connecting right now. Please try again in a moment.",
        role: MessageRole.celion,
        timestamp: DateTime.now(),
        mode: activeMode.value,
      ));
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Limit Modal ─────────────────────────────────────────────────────────
  void showLimitModal() {
    if (Get.isDialogOpen == true) return;
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF7C3AED).withOpacity(0.5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_clock_outlined,
                color: Color(0xFFA78BFA),
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'Chat Limit Reached',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                "You've reached your chat limit with Celion. Please come back after 5 hours.",
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 14,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Get.back();
                    Get.toNamed(AppRoutes.paywall);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Upgrade Now',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Get.back(),
                child: const Text(
                  'Not now',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: true,
    );
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _buildConversationHistory() {
    // Take last 20 messages (excluding the one just added)
    final relevant = messages.length > 1
        ? messages.sublist(0, messages.length - 1)
        : <CelionMessage>[];

    final window =
        relevant.length > 20 ? relevant.sublist(relevant.length - 20) : relevant;

    return window.map((m) {
      return {
        'role': m.role == MessageRole.celion ? 'assistant' : 'user',
        'content': m.content,
      };
    }).toList();
  }

  void setMode(CelionMode mode) => activeMode.value = mode;

  void clearError() => error.value = null;
}
