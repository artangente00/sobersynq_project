import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../models/user_credits.dart';

class CreditBalanceWidget extends StatelessWidget {
  final UserCredits credits;

  const CreditBalanceWidget({super.key, required this.credits});

  @override
  Widget build(BuildContext context) {
    final expires = credits.expiresAt;
    final expiresText = expires == null
        ? '—'
        : '${expires.month}/${expires.day}/${expires.year} ${_hhmm(expires)}';

    return Container(
      padding: EdgeInsets.all(UiScale.s(16)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UiScale.s(16)),
        color: Colors.white.withOpacity(0.08),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: UiScale.s(44),
            height: UiScale.s(44),
            decoration: BoxDecoration(
              color: const Color(0xFF00E5FF).withOpacity(0.18),
              borderRadius: BorderRadius.circular(UiScale.s(14)),
            ),
            child: Icon(
              Icons.schedule,
              color: const Color(0xFF00E5FF),
              size: UiScale.s(22),
            ),
          ),
          SizedBox(width: UiScale.s(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  credits.isActive ? 'Credits Active' : 'No Active Credits',
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: UiScale.s(16),
                  ),
                ),
                SizedBox(height: UiScale.s(4)),
                Text(
                  credits.isActive
                      ? '${credits.activeHours} hour(s) until $expiresText'
                      : 'Watch a scholarship video to earn time.',
                  style: AppTheme.caption.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _hhmm(DateTime d) {
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
