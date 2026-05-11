import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/oracle_controller.dart';

class ChatMessageWidget extends StatelessWidget {
  final OracleMessage message;
  final OracleController controller;

  const ChatMessageWidget({
    super.key,
    required this.message,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final isOracle = message.isFromOracle;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(
        mainAxisAlignment:
            isOracle ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          isOracle
              ? _buildOracleRow(context)
              : _buildUserBubble(context),
        ],
      ),
    );
  }

  Widget _buildOracleRow(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: screenWidth * 0.78),
          child: _buildOracleBubble(),
        ),
      ],
    );
  }

  Widget _buildOracleBubble() {
    return Container(
      padding: const EdgeInsets.all(1.2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEAF183),
            Color(0xFF00BDF0),
          ],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF111F35),
              Color(0xFF0B1325),
            ],
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 10),
              child: Image.asset(
                'assets/icons/CelionClean.png',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
              ),
            ),
            Expanded(child: _buildContent(true)),
          ],
        ),
      ),
    );
  }

  Widget _buildUserBubble(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.82,
        minWidth: 0,
      ),
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF8E97A8),
              width: 0.8,
            ),
          ),
          child: _buildContent(false),
        ),
      ),
    );
  }

  /// Strips markdown heading markers (###, ##, #) from any line and collapses
  /// excessive blank lines so the bubble doesn't have large gaps.
  String _sanitize(String text) {
    return text
        .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  List<TextSpan> _parseBoldText(String text, TextStyle base) {
    final spans = <TextSpan>[];
    final parts = text.split('**');
    for (int i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      spans.add(TextSpan(
        text: parts[i],
        style: i.isOdd ? base.copyWith(fontWeight: FontWeight.bold) : base,
      ));
    }
    return spans;
  }

  Widget _buildContent(bool isOracle) {
    return Column(
      crossAxisAlignment: isOracle ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isOracle) ...[
          Text(
            'Celion',
            style: AppTheme.caption.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
        ],
        RichText(
          text: TextSpan(
            children: _parseBoldText(
              _sanitize(message.text),
              AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 16,
                height: 1.2,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment:
              isOracle ? MainAxisAlignment.start : MainAxisAlignment.end,
          children: [
            Text(
              controller.getTimestamp(message),
              style: AppTheme.caption.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
