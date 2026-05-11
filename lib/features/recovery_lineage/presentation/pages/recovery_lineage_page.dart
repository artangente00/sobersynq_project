import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../domain/models/lineage_member.dart';
import '../../domain/models/manual_lineage_entry.dart';
import '../controllers/recovery_lineage_controller.dart';
import '../widgets/lineage_member_chip.dart';
import '../widgets/lineage_request_card.dart';
import '../widgets/lineage_tree_view.dart';

// Role/title palettes mapped by placement context.
const List<String> _upwardTitles = [
  'Sponsor',
  'Grand-Sponsor',
  'Great-Grand-Sponsor',
  'Great-Great-Grand-Sponsor',
  'Great³-Grand-Sponsor',
  'Great⁴-Grand-Sponsor',
];

const List<String> _downwardTitles = [
  'Sponsee',
  'Grand-Sponsee',
  'Great-Grand-Sponsee',
  'Great-Great-Grand-Sponsee',
  'Great³-Grand-Sponsee',
  'Great⁴-Grand-Sponsee',
];

const List<String> _lateralTitles = [
  'Sponsee Sibling',
  'Sponsor Sibling',
  'Cousin Sponsee',
  'Second Cousin Sponsee',
  'Third Cousin Sponsee',
];

const List<String> _extendedTitles = [
  'Sponsor Nephew/Niece',
  'Great-Sponsor Nephew/Niece',
  'Sponsor Uncle/Aunt',
  'Sponsor Great-Uncle/Aunt',
];

const List<String> _elderTitles = [
  'Lineage Elder',
  'Root Sponsor',
  'Primary Line Holder',
  'Legacy Sponsor',
];

class RecoveryLineagePage extends StatelessWidget {
  const RecoveryLineagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<RecoveryLineageController>()
        ? Get.find<RecoveryLineageController>()
        : Get.put(RecoveryLineageController(), permanent: true);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70),
          onPressed: () {
            // Close any overlays first
            Get.closeAllSnackbars();

            // Try Navigator first, fallback to Get.back()
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Get.back();
            }
          },
          tooltip: 'Back',
        ),
        title: const Text(
          'Recovery Lineage',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
      body: CustomBackground(
        child: SafeArea(
          top: false,
          child: Obx(() {
            if (controller.isLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }
            return _buildContent(context, controller);
          }),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    RecoveryLineageController controller,
  ) {
    final member = controller.currentMember.value;

    if (member == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.connect_without_contact,
              size: 48,
              color: Colors.white70,
            ),
            const SizedBox(height: 16),
            Text(
              'We could not load your recovery lineage right now.',
              style: AppTheme.bodyMedium.copyWith(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: controller.refreshLineage,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentPurple,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.refreshLineage,
      color: AppTheme.accentPurple,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(20),
          vertical: UiScale.s(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(controller),
            if (controller.errorMessage.value.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildErrorBanner(controller.errorMessage.value),
            ],
            const SizedBox(height: 20),
            _buildUnplacedSection(context, controller),
            const SizedBox(height: 24),
            _buildTreeSection(controller, member),
            const SizedBox(height: 24),
            _buildPlacedSection(context, controller),
            const SizedBox(height: 24),
            _buildLinkCard(context, controller),
            const SizedBox(height: 24),
            _buildRequestsSection(context, controller),
            const SizedBox(height: 24),
            _buildSearchSection(context, controller),
            _buildSupportiveCopy(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(RecoveryLineageController controller) {
    final member = controller.currentMember.value;
    final treeDepth = controller.ancestorChain.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recovery Lineage',
          style: AppTheme.headingMedium.copyWith(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Map your sponsor family, honor your lineage, and invite accountability.',
          style: AppTheme.bodyMedium.copyWith(color: Colors.white70),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (member != null)
              CircleAvatar(
                backgroundColor: AppTheme.accentPurple.withAlpha(77),
                child: Text(
                  member.initials,
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(width: 12),
            Text(
              '${treeDepth.clamp(0, 5)}-generation view',
              style: AppTheme.bodyMedium.copyWith(color: Colors.white70),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUnplacedSection(
    BuildContext context,
    RecoveryLineageController controller,
  ) {
    final pending = controller.unplacedConnections.toList();
    if (pending.isEmpty) {
      return const SizedBox.shrink();
    }

    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Connections to Place',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Accepted sponsors, sponsees, and tags stay here until you place them on your family tree.',
            style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          ...pending.map(
            (member) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LineageMemberChip(
                member: member,
                inlineTrailing: true,
                trailing: ElevatedButton(
                  onPressed: () =>
                      _showMemberPlacementSheet(context, controller, member),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Place on tree'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _roleOptionsFor(ManualPlacement placement) {
    switch (placement) {
      case ManualPlacement.ancestor:
        return [..._upwardTitles, ..._elderTitles, ..._extendedTitles];
      case ManualPlacement.sponsee:
        return [..._downwardTitles, ..._extendedTitles];
      case ManualPlacement.sibling:
        return [..._lateralTitles, ..._extendedTitles];
    }
  }

  Widget _rolePicker({
    required ManualPlacement placement,
    required String selected,
    required ValueChanged<String> onSelect,
  }) {
    final options = _roleOptionsFor(placement);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Role label',
          style: AppTheme.caption.copyWith(
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options
              .map(
                (item) => ChoiceChip(
                  label: Text(item),
                  selected: selected == item,
                  onSelected: (_) => onSelect(item),
                  selectedColor: AppTheme.accentPurple.withAlpha(60),
                  backgroundColor: AppTheme.surfaceColor,
                  labelStyle: AppTheme.caption.copyWith(
                    color: selected == item
                        ? Colors.white
                        : AppTheme.textPrimary,
                    fontWeight: selected == item
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: selected == item
                        ? AppTheme.accentPurple
                        : AppTheme.accentPurple.withAlpha(77),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildPlacedSection(
    BuildContext context,
    RecoveryLineageController controller,
  ) {
    final placed = [
      ...controller.manualAncestors.toList(),
      ...controller.manualSiblings.toList(),
      ...controller.manualSponsees.toList(),
    ];

    if (placed.isEmpty) {
      return const SizedBox.shrink();
    }

    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'On Your Family Tree',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Remove anyone from the tree and keep them in your connections list.',
            style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          ...placed.map(
            (member) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LineageMemberChip(
                member: member,
                subtitle:
                    controller.manualSubtitleFor(member) ?? member.role.name,
                inlineTrailing: true,
                trailing: TextButton(
                  onPressed: () => controller.removePlacedConnection(member),
                  child: const Text('Remove from tree'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTreeSection(
    RecoveryLineageController controller,
    LineageMember member,
  ) {
    return CustomCard(
      padding: const EdgeInsets.all(0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Interactive Family Tree',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            LineageTreeView(
              root: member,
              ancestors: [...controller.manualAncestors.toList()],
              siblings: [...controller.manualSiblings.toList()],
              sponsees: [...controller.manualSponsees.toList()],
              subtitleBuilder: controller.manualSubtitleFor,
            ),
            if (member.sponsorId != null && member.sponsorId!.isNotEmpty) ...[
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: controller.removeSponsor,
                  icon: const Icon(Icons.link_off),
                  label: const Text('Remove Sponsor'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildManualEntrySection(
    BuildContext context,
    RecoveryLineageController controller,
  ) {
    final pending = controller.pendingManualEntries.toList();
    final placedCount =
        controller.manualAncestors.length +
        controller.manualSponsees.length +
        controller.manualSiblings.length;

    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manual Labeling',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Add a person, choose their role, and place them yourself. Nothing moves automatically.',
                      style: AppTheme.caption.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showManualEntrySheet(context, controller),
                icon: const Icon(Icons.add),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentPurple,
                  foregroundColor: Colors.white,
                ),
                label: const Text('Add Person'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (pending.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor.withAlpha(230),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'No pending manual entries. Add someone to label and place.',
                style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pending (not on tree)',
                  style: AppTheme.caption.copyWith(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                ...pending.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceColor.withAlpha(230),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.accentPurple.withAlpha(64),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.displayName,
                                  style: AppTheme.bodyMedium.copyWith(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  entry.roleLabel,
                                  style: AppTheme.caption.copyWith(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                controller.placeManualEntry(entry.id),
                            child: const Text('Place on tree'),
                          ),
                          IconButton(
                            onPressed: () =>
                                controller.removeManualEntry(entry.id),
                            icon: const Icon(Icons.close_rounded),
                            tooltip: 'Remove',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          if (placedCount > 0) ...[
            const SizedBox(height: 12),
            Text(
              'Placed manually',
              style: AppTheme.caption.copyWith(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...controller.manualAncestors
                    .map(
                      (member) => LineageMemberChip(
                        member: member,
                        subtitle:
                            controller.manualSubtitleFor(member) ??
                            'Sponsor line',
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () =>
                              controller.removeManualEntry(member.id),
                        ),
                      ),
                    )
                    .toList(),
                ...controller.manualSiblings
                    .map(
                      (member) => LineageMemberChip(
                        member: member,
                        subtitle:
                            controller.manualSubtitleFor(member) ??
                            'Sponsee sibling',
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () =>
                              controller.removeManualEntry(member.id),
                        ),
                      ),
                    )
                    .toList(),
                ...controller.manualSponsees
                    .map(
                      (member) => LineageMemberChip(
                        member: member,
                        subtitle:
                            controller.manualSubtitleFor(member) ??
                            'Sponsee line',
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () =>
                              controller.removeManualEntry(member.id),
                        ),
                      ),
                    )
                    .toList(),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLinkCard(
    BuildContext context,
    RecoveryLineageController controller,
  ) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Lineage Link',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Share this code with your sponsor or sponsees to connect.',
                      style: AppTheme.caption.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(text: controller.activeLinkCode.value),
                  );
                  Get.snackbar(
                    'Lineage Link Copied',
                    'Share it to grow your recovery family.',
                    snackPosition: SnackPosition.BOTTOM,
                  );
                },
                icon: const Icon(Icons.copy_all),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.accentPurple.withAlpha(26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  controller.activeLinkCode.value,
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: 20,
                    color: AppTheme.accentPurple,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ElevatedButton(
                  onPressed: () => _showLinkCodeSheet(context, controller),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Connect via Code'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestsSection(
    BuildContext context,
    RecoveryLineageController controller,
  ) {
    final incoming = controller.incomingRequests.toList();
    final outgoing = controller.outgoingRequests.toList();

    if (incoming.isEmpty && outgoing.isEmpty) {
      return CustomCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pending Requests',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Invite or approve connections to grow your recovery network.',
              style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
            ),
          ],
        ),
      );
    }

    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pending Requests',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          if (incoming.isNotEmpty) ...[
            Text(
              'Awaiting Your Approval',
              style: AppTheme.caption.copyWith(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...incoming.map((request) {
              final counterpart = controller.findMember(request.requesterId);
              return LineageRequestCard(
                request: request,
                isIncoming: true,
                counterpart: counterpart,
                onAccept: () => controller.respondToRequest(
                  requestId: request.id,
                  accept: true,
                ),
                onDecline: () => controller.respondToRequest(
                  requestId: request.id,
                  accept: false,
                ),
              );
            }),
            const SizedBox(height: 12),
          ],
          if (outgoing.isNotEmpty) ...[
            Text(
              'Waiting on Others',
              style: AppTheme.caption.copyWith(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...outgoing.map((request) {
              final counterpart = controller.findMember(request.targetId);
              return LineageRequestCard(
                request: request,
                isIncoming: false,
                counterpart: counterpart,
                onCancel: () => controller.cancelOutgoingRequest(request.id),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchSection(
    BuildContext context,
    RecoveryLineageController controller,
  ) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Find and Connect',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Search the Sober SYNQ community to add your sponsor, sponsees, or tag allies.',
            style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          TextField(
            textInputAction: TextInputAction.search,
            onSubmitted: controller.searchUsers,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search by name, email, or lineage code',
              filled: true,
              fillColor: AppTheme.surfaceColor.withAlpha(230),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: AppTheme.accentPurple.withAlpha(77),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Obx(
            () => controller.isSearching.value
                ? const Center(child: CircularProgressIndicator())
                : controller.searchResults.isEmpty
                ? Text(
                    'No results yet. Try searching for a sponsor or accountability partner.',
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  )
                : Column(
                    children: controller.searchResults
                        .map(
                          (member) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: LineageMemberChip(
                              member: member,
                              trailing: _buildSearchActions(
                                context,
                                controller,
                                member,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchActions(
    BuildContext context,
    RecoveryLineageController controller,
    LineageMember member,
  ) {
    final isSponsor = controller.isCurrentSponsor(member.id);
    final hasOutgoing = controller.hasOutgoingRequestTo(member.id);
    final hasIncoming = controller.hasIncomingRequestFrom(member.id);
    final isTagged = controller.isTaggedWith(member.id);

    if (isSponsor) {
      return _statusPill('Current Sponsor');
    }

    return Wrap(
      spacing: 8,
      children: [
        ElevatedButton(
          onPressed: isTagged || hasIncoming
              ? null
              : () => controller.sendTagRequest(member),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentPurple,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 36),
          ),
          child: Text(
            isTagged
                ? 'Tagged'
                : hasIncoming
                ? 'Awaiting Approval'
                : 'Tag Friend',
          ),
        ),
      ],
    );
  }

  Widget _statusPill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.accentPurple.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTheme.caption.copyWith(
          color: AppTheme.accentPurple,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildSupportiveCopy() {
    return Text(
      'Tip: Sponsor relationships deepen when both people opt-in. Tag peers when you both agree to honor the journey together.',
      style: AppTheme.caption.copyWith(color: Colors.white70),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withAlpha(38),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTheme.caption.copyWith(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  void _showLinkCodeSheet(
    BuildContext context,
    RecoveryLineageController controller,
  ) {
    final codeController = TextEditingController();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Connect via Lineage Code',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Enter code',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        controller.connectViaLinkCode(codeController.text);
                        Navigator.of(ctx).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentPurple,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Send Request'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMemberPlacementSheet(
    BuildContext context,
    RecoveryLineageController controller,
    LineageMember member,
  ) {
    ManualPlacement placement = ManualPlacement.sponsee;
    String selectedRole = _roleOptionsFor(placement).first;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            return SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      // Keep sheet within viewport while allowing scroll.
                      maxHeight: constraints.maxHeight * 0.92,
                    ),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        24,
                        20,
                        24 + bottomInset,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Manual label for ${member.displayName}',
                            style: AppTheme.headingMedium.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tagged connections stay off the tree until you place them.',
                            style: AppTheme.caption.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<ManualPlacement>(
                            value: placement,
                            items: const [
                              DropdownMenuItem(
                                value: ManualPlacement.ancestor,
                                child: Text('Upward (Sponsor / Grand-Sponsor)'),
                              ),
                              DropdownMenuItem(
                                value: ManualPlacement.sponsee,
                                child: Text(
                                  'Downward (Sponsee / Grand-Sponsee)',
                                ),
                              ),
                              DropdownMenuItem(
                                value: ManualPlacement.sibling,
                                child: Text('Lateral (Sibling / Cousin)'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  placement = value;
                                  final options = _roleOptionsFor(placement);
                                  selectedRole = options.isNotEmpty
                                      ? options.first
                                      : 'Tagged Connection';
                                });
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Placement',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _rolePicker(
                            placement: placement,
                            selected: selectedRole,
                            onSelect: (value) =>
                                setState(() => selectedRole = value),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.of(ctx).pop(),
                                  child: const Text('Cancel'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    controller.placeTaggedMemberOnTree(
                                      member: member,
                                      placement: placement,
                                      roleLabel: selectedRole,
                                    );
                                    Navigator.of(ctx).pop();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.accentPurple,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Add'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  void _showManualEntrySheet(
    BuildContext context,
    RecoveryLineageController controller,
  ) {
    final nameController = TextEditingController();
    ManualPlacement placement = ManualPlacement.sponsee;
    String selectedRole = _roleOptionsFor(placement).first;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            return SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: constraints.maxHeight * 0.92,
                    ),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        24,
                        20,
                        24 + bottomInset,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add Manual Person',
                            style: AppTheme.headingMedium.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Name',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<ManualPlacement>(
                            value: placement,
                            items: const [
                              DropdownMenuItem(
                                value: ManualPlacement.ancestor,
                                child: Text('Upward (Sponsor / Grand-Sponsor)'),
                              ),
                              DropdownMenuItem(
                                value: ManualPlacement.sponsee,
                                child: Text(
                                  'Downward (Sponsee / Grand-Sponsee)',
                                ),
                              ),
                              DropdownMenuItem(
                                value: ManualPlacement.sibling,
                                child: Text('Lateral (Sibling / Cousin)'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  placement = value;
                                  final options = _roleOptionsFor(placement);
                                  selectedRole = options.isNotEmpty
                                      ? options.first
                                      : 'Sponsee';
                                });
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Placement',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _rolePicker(
                            placement: placement,
                            selected: selectedRole,
                            onSelect: (value) =>
                                setState(() => selectedRole = value),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.of(ctx).pop(),
                                  child: const Text('Cancel'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    controller.addManualEntry(
                                      name: nameController.text,
                                      placement: placement,
                                      roleLabel: selectedRole,
                                    );
                                    Navigator.of(ctx).pop();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.accentPurple,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Save to Pending'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
