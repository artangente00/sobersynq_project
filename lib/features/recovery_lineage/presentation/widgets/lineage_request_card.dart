import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/models/lineage_member.dart';
import '../../domain/models/lineage_request.dart';
import 'lineage_member_chip.dart';

class LineageRequestCard extends StatelessWidget {
  const LineageRequestCard({
    super.key,
    required this.request,
    required this.isIncoming,
    this.counterpart,
    this.onAccept,
    this.onDecline,
    this.onCancel,
  });

  final LineageRequest request;
  final bool isIncoming;
  final LineageMember? counterpart;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.accentPurple.withAlpha(51),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _title,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.accentPurple.withAlpha(26),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  request.isSponsorRequest ? 'Sponsor Link' : 'Tag Request',
                  style: AppTheme.caption.copyWith(
                    color: AppTheme.accentPurple,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LineageMemberChip(
            member: counterpart ??
                LineageMember(
                  id: '',
                  displayName: isIncoming
                      ? request.requesterId
                      : request.targetId,
                ),
            subtitle: isIncoming ? 'Requested Connection' : 'Awaiting Consent',
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: _buildActions(),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    if (isIncoming) {
      return Wrap(
        spacing: 12,
        children: [
          OutlinedButton(
            onPressed: onDecline,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textSecondary,
              side: BorderSide(color: AppTheme.textSecondary.withAlpha(102)),
            ),
            child: const Text('Decline'),
          ),
          ElevatedButton(
            onPressed: onAccept,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Accept'),
          ),
        ],
      );
    }

    return OutlinedButton(
      onPressed: onCancel,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.accentPurple,
        side: BorderSide(color: AppTheme.accentPurple.withAlpha(153)),
      ),
      child: const Text('Cancel Request'),
    );
  }

  String get _title {
    if (isIncoming) {
      return request.isSponsorRequest
          ? 'Sponsor Request'
          : 'Tagging Permission';
    }

    return request.isSponsorRequest ? 'Awaiting Sponsor Confirmation' : 'Tag Request Pending';
  }
}
