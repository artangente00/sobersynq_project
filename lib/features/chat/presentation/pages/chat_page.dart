import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/chat_controller.dart';

class ChatPage extends StatelessWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments as Map<String, dynamic>? ?? {};
    final peerUid = (args['peerUid'] ?? '').toString();
    final peerName = (args['peerName'] ?? 'Community Member').toString();
    final peerPhotoUrl = (args['peerPhotoUrl'] ?? '').toString();

    final controller = Get.put(
      ChatController(
        peerUid: peerUid,
        peerName: peerName,
        peerPhotoUrl: peerPhotoUrl,
      ),
      tag: 'chat_$peerUid',
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        title: Obx(
          () => Text(
            controller.peerDisplayName.value,
            style: AppTheme.headingMedium.copyWith(
              fontSize: UiScale.s(18),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: Column(
        children: [
          Expanded(
            child: Obx(() {
              final messages = controller.messages;
              if (messages.isEmpty) {
                return Center(
                  child: Obx(
                    () => Text(
                      'Say hello to ${controller.peerDisplayName.value}',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: EdgeInsets.all(UiScale.s(16)),
                itemCount: messages.length,
                itemBuilder: (_, idx) {
                  final msg = messages[idx];
                  final isMine = msg.isMine;
                  return Align(
                    alignment: isMine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: EdgeInsets.symmetric(vertical: UiScale.s(6)),
                      padding: EdgeInsets.symmetric(
                        horizontal: UiScale.s(14),
                        vertical: UiScale.s(10),
                      ),
                      decoration: BoxDecoration(
                        color: isMine
                            ? AppTheme.accentPurple.withOpacity(0.8)
                            : AppTheme.surfaceColor.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(UiScale.s(14)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg.text,
                            style: AppTheme.bodyMedium.copyWith(
                              color: isMine
                                  ? Colors.white
                                  : AppTheme.textPrimary,
                              fontSize: UiScale.s(14),
                            ),
                          ),
                          SizedBox(height: UiScale.s(4)),
                          Text(
                            _formatTime(msg.createdAt),
                            style: AppTheme.caption.copyWith(
                              color:
                                  (isMine
                                          ? Colors.white
                                          : AppTheme.textSecondary)
                                      .withOpacity(0.8),
                              fontSize: UiScale.s(11),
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
          _ChatComposer(controller: controller),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final two = (int v) => v.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}';
  }
}

class _ChatComposer extends StatelessWidget {
  const _ChatComposer({required this.controller});

  final ChatController controller;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          UiScale.s(12),
          UiScale.s(8),
          UiScale.s(12),
          UiScale.s(12),
        ),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor.withOpacity(0.8),
          border: Border(
            top: BorderSide(
              color: AppTheme.buttonColor.withOpacity(0.2),
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller.textController,
                minLines: 1,
                maxLines: 4,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: UiScale.s(14),
                ),
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: AppTheme.caption.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: UiScale.s(12),
                    vertical: UiScale.s(10),
                  ),
                  filled: true,
                  fillColor: AppTheme.backgroundColor.withOpacity(0.8),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(UiScale.s(12)),
                    borderSide: BorderSide(
                      color: AppTheme.buttonColor.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(UiScale.s(12)),
                    borderSide: BorderSide(
                      color: AppTheme.accentPurple.withOpacity(0.7),
                      width: 1.2,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: UiScale.s(10)),
            Obx(
              () => IconButton(
                onPressed: controller.isSending.value
                    ? null
                    : controller.sendMessage,
                icon: controller.isSending.value
                    ? SizedBox(
                        width: UiScale.s(18),
                        height: UiScale.s(18),
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
