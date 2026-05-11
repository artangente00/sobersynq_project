import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../domain/models/lineage_member.dart';
import '../../domain/models/manual_lineage_entry.dart';
import '../../domain/models/lineage_request.dart';

class RecoveryLineageController extends GetxController {
  RecoveryLineageController({
    FirestoreService? firestoreService,
    FirebaseAuthService? authService,
  })  : _firestoreService =
            firestoreService ?? Get.find<FirestoreService>(),
        _authService = authService ?? Get.find<FirebaseAuthService>();

  final FirestoreService _firestoreService;
  final FirebaseAuthService _authService;

  final RxBool isLoading = true.obs;
  final RxBool isSearching = false.obs;
  final Rxn<LineageMember> currentMember = Rxn<LineageMember>();
  final RxList<LineageMember> ancestorChain = <LineageMember>[].obs;
  final RxList<LineageMember> directSponsees = <LineageMember>[].obs;
  final RxList<LineageMember> siblingSponsees = <LineageMember>[].obs;
  final RxList<LineageMember> taggedMembers = <LineageMember>[].obs;
  final RxList<LineageMember> manualAncestors = <LineageMember>[].obs;
  final RxList<LineageMember> manualSponsees = <LineageMember>[].obs;
  final RxList<LineageMember> manualSiblings = <LineageMember>[].obs;
  final RxList<ManualLineageEntry> pendingManualEntries =
      <ManualLineageEntry>[].obs;
  final RxMap<String, String> manualSubtitles = <String, String>{}.obs;
  final RxList<LineageMember> unplacedConnections = <LineageMember>[].obs;
  final RxList<_StoredPlacement> storedPlacements = <_StoredPlacement>[].obs;

  final RxList<LineageRequest> incomingRequests = <LineageRequest>[].obs;
  final RxList<LineageRequest> outgoingRequests = <LineageRequest>[].obs;

  final RxList<LineageMember> searchResults = <LineageMember>[].obs;
  final RxString activeLinkCode = ''.obs;
  final RxString errorMessage = ''.obs;
  final RxMap<String, LineageMember> memberCache =
      <String, LineageMember>{}.obs;

  StreamSubscription<List<Map<String, dynamic>>>? _incomingSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _outgoingSubscription;

  @override
  void onInit() {
    super.onInit();
    errorMessage.value = '';
    _bootstrap();
  }

  @override
  void onClose() {
    _incomingSubscription?.cancel();
    _outgoingSubscription?.cancel();
    super.onClose();
  }

  Future<void> refreshLineage() async {
    errorMessage.value = '';
    await _loadCurrentMember(force: true);
    await _synchronizeLineage();
  }

  Future<void> _bootstrap() async {
    errorMessage.value = '';
    await _loadCurrentMember();
    _listenToRequests();
    await _synchronizeLineage();
    isLoading.value = false;
  }

  Future<void> _loadCurrentMember({bool force = false}) async {
    final user = _authService.currentUser;
    if (user == null) {
      currentMember.value = null;
      return;
    }

    if (!force && currentMember.value != null) {
      return;
    }

    try {
      errorMessage.value = '';
      final profile = await _firestoreService.getUserProfile(user.uid);
      if (profile == null) {
        currentMember.value = null;
        return;
      }

      final member = LineageMember.fromMap(
        profile,
        id: user.uid,
        role: LineageRole.self,
      );
      currentMember.value = member;
      memberCache[member.id] = member;

      final existingCode = profile['lineageLinkCode']?.toString() ?? '';
      if (existingCode.trim().isNotEmpty) {
        activeLinkCode.value = existingCode.trim();
      } else {
        final generated = await _firestoreService.ensureLineageLinkCode(user.uid);
        activeLinkCode.value = generated;
      }
    } catch (e) {
      errorMessage.value = 'Unable to load your lineage profile';
      debugPrint('RecoveryLineageController::_loadCurrentMember error: $e');
    }
  }

  Future<void> _synchronizeLineage() async {
    final member = currentMember.value;
    if (member == null) return;

    try {
      final refreshedProfile =
          await _firestoreService.getUserProfile(member.id);
      if (refreshedProfile != null) {
        currentMember.value = LineageMember.fromMap(
          refreshedProfile,
          id: member.id,
          role: LineageRole.self,
        );
        memberCache[member.id] = currentMember.value!;
      }

      await _loadConnectionsForPlacement();
      await _restoreStoredPlacements();
      ancestorChain.clear();
      directSponsees.clear();
      siblingSponsees.clear();
      errorMessage.value = '';
    } catch (e) {
      errorMessage.value = 'Unable to load lineage connections';
      debugPrint('RecoveryLineageController::_synchronizeLineage error: $e');
    }
  }

  /// Manual lineage helpers (UI-only, not persisted)
  void addManualEntry({
    required String name,
    required ManualPlacement placement,
    required String roleLabel,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final entry = ManualLineageEntry(
      id: 'manual-${DateTime.now().microsecondsSinceEpoch}',
      displayName: trimmed,
      placement: placement,
      roleLabel: roleLabel.trim().isEmpty ? 'Manual' : roleLabel.trim(),
    );

    pendingManualEntries.insert(0, entry);
  }

  void placeManualEntry(String entryId) {
    ManualLineageEntry? entry;
    for (final item in pendingManualEntries) {
      if (item.id == entryId) {
        entry = item;
        break;
      }
    }
    if (entry == null) return;

    final member = LineageMember(
      id: entry.id,
      displayName: entry.displayName,
      role: _mapPlacementToRole(entry.placement),
      generation: entry.placement == ManualPlacement.ancestor ? 1 : 0,
    );

    manualSubtitles[entry.id] = entry.roleLabel;

    switch (entry.placement) {
      case ManualPlacement.ancestor:
        manualAncestors.add(member);
        break;
      case ManualPlacement.sponsee:
        manualSponsees.add(member);
        break;
      case ManualPlacement.sibling:
        manualSiblings.add(member);
        break;
    }

    pendingManualEntries.removeWhere((item) => item.id == entryId);
    _persistPlacements();
  }

  void removeManualEntry(String entryId) {
    pendingManualEntries.removeWhere((item) => item.id == entryId);
    manualAncestors.removeWhere((item) => item.id == entryId);
    manualSponsees.removeWhere((item) => item.id == entryId);
    manualSiblings.removeWhere((item) => item.id == entryId);
    manualSubtitles.remove(entryId);
    _persistPlacements();
  }

  String? manualSubtitleFor(LineageMember member) {
    return manualSubtitles[member.id];
  }

  void placeTaggedMemberOnTree({
    required LineageMember member,
    required ManualPlacement placement,
    required String roleLabel,
  }) {
    placeConnectionOnTree(
      member: member,
      placement: placement,
      roleLabel: roleLabel,
    );
  }

  void placeConnectionOnTree({
    required LineageMember member,
    required ManualPlacement placement,
    required String roleLabel,
  }) {
    final label = roleLabel.trim().isEmpty
        ? 'Tagged Connection'
        : roleLabel.trim();

    // Avoid duplicate placements across buckets.
    manualAncestors.removeWhere((item) => item.id == member.id);
    manualSponsees.removeWhere((item) => item.id == member.id);
    manualSiblings.removeWhere((item) => item.id == member.id);

    final mappedRole = _mapPlacementToRole(placement);
    final placedMember = member.copyWith(
      role: mappedRole,
      generation: placement == ManualPlacement.ancestor ? 1 : 0,
    );

    manualSubtitles[member.id] = label;

    switch (placement) {
      case ManualPlacement.ancestor:
        manualAncestors.add(placedMember);
        break;
      case ManualPlacement.sponsee:
        manualSponsees.add(placedMember);
        break;
      case ManualPlacement.sibling:
        manualSiblings.add(placedMember);
        break;
    }

    unplacedConnections.removeWhere((item) => item.id == member.id);
    _persistPlacements();
  }

  void removePlacedConnection(LineageMember member) {
    manualAncestors.removeWhere((item) => item.id == member.id);
    manualSponsees.removeWhere((item) => item.id == member.id);
    manualSiblings.removeWhere((item) => item.id == member.id);
    manualSubtitles.remove(member.id);

    final alreadyQueued =
        unplacedConnections.any((item) => item.id == member.id);
    if (!alreadyQueued) {
      unplacedConnections.add(member);
    }
    _persistPlacements();
  }

  LineageRole _mapPlacementToRole(ManualPlacement placement) {
    switch (placement) {
      case ManualPlacement.ancestor:
        return LineageRole.ancestor;
      case ManualPlacement.sponsee:
        return LineageRole.sponsee;
      case ManualPlacement.sibling:
        return LineageRole.sibling;
    }
  }

  Future<void> _loadConnectionsForPlacement() async {
    final member = currentMember.value;
    if (member == null) return;

    final connections = <LineageMember>[];

    final sponseeDocs = await _firestoreService.fetchSponsees(member.id);
    final sponseeNodes = sponseeDocs
        .map(
          (doc) => LineageMember.fromMap(
            doc,
            id: doc['uid']?.toString() ?? '',
            role: LineageRole.sponsee,
            generation: -1,
          ),
        )
        .where((node) => node.id.isNotEmpty)
        .toList();
    connections.addAll(sponseeNodes);

    if (member.sponsorId != null && member.sponsorId!.isNotEmpty) {
      final sponsorProfile =
          await _firestoreService.getUserProfile(member.sponsorId!);
      if (sponsorProfile != null) {
        connections.add(
          LineageMember.fromMap(
            sponsorProfile,
            id: member.sponsorId!,
            role: LineageRole.ancestor,
            generation: 1,
          ),
        );
      }
    }

    // Accepted tags become unplaced connections until user places them.
    final tagDocs = await _firestoreService.fetchLineageTags(member.id);
    final tagNodes = tagDocs
        .map(
          (doc) => LineageMember.fromMap(
            doc,
            id: doc['uid']?.toString() ?? '',
            role: LineageRole.tag,
          ),
        )
        .where((node) => node.id.isNotEmpty)
        .toList();
    taggedMembers.assignAll(tagNodes);
    connections.addAll(tagNodes);

    final placedIds = <String>{
      ...manualAncestors.map((m) => m.id),
      ...manualSiblings.map((m) => m.id),
      ...manualSponsees.map((m) => m.id),
    };

    unplacedConnections.assignAll(
      connections.where((conn) => !placedIds.contains(conn.id)).toList(),
    );
  }

  Future<void> _restoreStoredPlacements() async {
    final user = _authService.currentUser;
    if (user == null) return;

    try {
      manualAncestors.clear();
      manualSponsees.clear();
      manualSiblings.clear();
      manualSubtitles.clear();

      final placements =
          await _firestoreService.fetchLineagePlacements(user.uid);
      final parsed = placements
          .map((map) => _StoredPlacement.fromMap(map))
          .whereType<_StoredPlacement>()
          .toList();

      storedPlacements.assignAll(parsed);

      for (final placement in parsed) {
        final member = _memberFromPlacement(placement);
        manualSubtitles[member.id] = placement.roleLabel;

        switch (placement.placement) {
          case ManualPlacement.ancestor:
            manualAncestors.add(member);
            break;
          case ManualPlacement.sponsee:
            manualSponsees.add(member);
            break;
          case ManualPlacement.sibling:
            manualSiblings.add(member);
            break;
        }
        unplacedConnections.removeWhere((item) => item.id == member.id);
      }
    } catch (e) {
      debugPrint('RecoveryLineageController::_restoreStoredPlacements $e');
    }
  }

  Future<void> _persistPlacements() async {
    final user = _authService.currentUser;
    if (user == null) return;

    try {
      final placements = <_StoredPlacement>[
        ...manualAncestors
            .map((m) => _StoredPlacement.fromMember(m, ManualPlacement.ancestor,
                manualSubtitles[m.id] ?? '')),
        ...manualSponsees
            .map((m) => _StoredPlacement.fromMember(m, ManualPlacement.sponsee,
                manualSubtitles[m.id] ?? '')),
        ...manualSiblings
            .map((m) => _StoredPlacement.fromMember(m, ManualPlacement.sibling,
                manualSubtitles[m.id] ?? '')),
      ];

      storedPlacements.assignAll(placements);
      await _firestoreService.saveLineagePlacements(
        user.uid,
        placements.map((p) => p.toMap()).toList(),
      );
    } catch (e) {
      debugPrint('RecoveryLineageController::_persistPlacements $e');
    }
  }

  LineageMember _memberFromPlacement(_StoredPlacement placement) {
    final existing = _firstWhereOrNull(
      unplacedConnections,
      placement.memberId,
    );
    if (existing != null) {
      return existing.copyWith(
        role: _mapPlacementToRole(placement.placement),
      );
    }

    return LineageMember(
      id: placement.memberId,
      displayName: placement.displayName,
      photoUrl: placement.photoUrl,
      email: placement.email,
      role: _mapPlacementToRole(placement.placement),
    );
  }

  void _listenToRequests() {
    final user = _authService.currentUser;
    if (user == null) return;

    _incomingSubscription?.cancel();
    _outgoingSubscription?.cancel();

    _incomingSubscription = _firestoreService
        .streamPendingLineageRequests(user.uid)
        .listen((items) {
      final mapped = items
          .map(
            (item) => LineageRequest.fromMap({
              ...item,
              'id': item['id']?.toString() ?? '',
            }),
          )
          .toList();
      incomingRequests.assignAll(mapped);
      Future.microtask(
        () => _hydrateRequestMembers(mapped, incoming: true),
      );
    });

    _outgoingSubscription = _firestoreService
        .streamOutgoingLineageRequests(user.uid)
        .listen((items) {
      final mapped = items
          .map(
            (item) => LineageRequest.fromMap({
              ...item,
              'id': item['id']?.toString() ?? '',
            }),
          )
          .toList();
      outgoingRequests.assignAll(mapped);
      Future.microtask(
        () => _hydrateRequestMembers(mapped, incoming: false),
      );
    });
  }

  Future<void> _hydrateRequestMembers(
    List<LineageRequest> requests, {
    required bool incoming,
  }) async {
    for (final request in requests) {
      final counterpartId =
          incoming ? request.requesterId : request.targetId;
      await _preloadMember(counterpartId);
    }
  }

  Future<LineageMember?> _preloadMember(String userId) async {
    if (userId.isEmpty) return null;
    if (memberCache.containsKey(userId)) {
      return memberCache[userId];
    }

    if (currentMember.value?.id == userId) {
      memberCache[userId] = currentMember.value!;
      return currentMember.value;
    }

    try {
      final profile = await _firestoreService.getUserProfile(userId);
      if (profile == null) return null;
      final member = LineageMember.fromMap(
        profile,
        id: userId,
        role: LineageRole.sibling,
      );
      memberCache[userId] = member;
      return member;
    } catch (e) {
      debugPrint('RecoveryLineageController::_preloadMember error: $e');
      return null;
    }
  }

  LineageMember? findMember(String userId) {
    if (userId.isEmpty) return null;
    if (currentMember.value?.id == userId) {
      return currentMember.value;
    }
    return memberCache[userId];
  }

  bool hasOutgoingRequestTo(String userId) {
    return outgoingRequests
        .any((request) => request.targetId == userId && request.isPending);
  }

  bool hasIncomingRequestFrom(String userId) {
    return incomingRequests
        .any((request) => request.requesterId == userId && request.isPending);
  }

  bool isTaggedWith(String userId) {
    return taggedMembers.any((member) => member.id == userId);
  }

  bool isCurrentSponsor(String userId) {
    return currentMember.value?.sponsorId == userId;
  }

  Future<void> removeSponsor() async {
    final member = currentMember.value;
    if (member == null) return;
    try {
      await _firestoreService.removeSponsorRelationship(member.id);
      await refreshLineage();
    } catch (e) {
      errorMessage.value = 'Unable to remove sponsor connection';
      debugPrint('RecoveryLineageController::removeSponsor error: $e');
    }
  }

  Future<void> removeTag(String taggedUserId) async {
    final member = currentMember.value;
    if (member == null) return;
    try {
      await _firestoreService.removeLineageTag(
        userId: member.id,
        taggedUserId: taggedUserId,
      );
      await _loadConnectionsForPlacement();
    } catch (e) {
      errorMessage.value = 'Unable to remove tagged connection';
      debugPrint('RecoveryLineageController::removeTag error: $e');
    }
  }

  Future<void> respondToRequest({
    required String requestId,
    required bool accept,
  }) async {
    try {
      await _firestoreService.respondToLineageRequest(
        requestId: requestId,
        accept: accept,
      );
      await refreshLineage();
    } catch (e) {
      errorMessage.value = 'Unable to update request';
      debugPrint('RecoveryLineageController::respondToRequest error: $e');
    }
  }

  Future<void> sendSponsorRequest(LineageMember target) async {
    final member = currentMember.value;
    if (member == null || target.id.isEmpty) return;

    try {
      await _firestoreService.sendLineageRequest(
        requesterId: member.id,
        targetId: target.id,
        type: 'sponsor_link',
      );
    } catch (e) {
      errorMessage.value = 'Unable to send sponsor request';
      debugPrint('RecoveryLineageController::sendSponsorRequest error: $e');
    }
  }

  Future<void> sendTagRequest(LineageMember target) async {
    final member = currentMember.value;
    if (member == null || target.id.isEmpty) return;

    try {
      await _firestoreService.sendLineageRequest(
        requesterId: member.id,
        targetId: target.id,
        type: 'lineage_tag',
      );
    } catch (e) {
      errorMessage.value = 'Unable to send tag request';
      debugPrint('RecoveryLineageController::sendTagRequest error: $e');
    }
  }

  Future<void> cancelOutgoingRequest(String requestId) async {
    try {
      await _firestoreService.cancelLineageRequest(requestId);
    } catch (e) {
      errorMessage.value = 'Unable to cancel request';
      debugPrint('RecoveryLineageController::cancelOutgoingRequest error: $e');
    }
  }

  Future<void> searchUsers(String query) async {
    final member = currentMember.value;
    if (member == null) return;

    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      searchResults.clear();
      return;
    }

    try {
      isSearching.value = true;
      final normalizedCode =
          trimmed.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();

      final results = await _firestoreService.searchUsers(trimmed, limit: 25);
      final mapped = results
          .map(
            (doc) => LineageMember.fromMap(
              doc,
              id: doc['uid']?.toString() ?? '',
              role: LineageRole.sibling,
            ),
          )
          .where((node) => node.id.isNotEmpty && node.id != member.id)
          .toList();

      if (normalizedCode.length == 6) {
        final codeMatch =
            await _firestoreService.getUserByLinkCode(normalizedCode);
        if (codeMatch != null) {
          final codeMember = LineageMember.fromMap(
            codeMatch,
            id: codeMatch['uid']?.toString() ?? '',
            role: LineageRole.sibling,
          );
          if (codeMember.id.isNotEmpty &&
              codeMember.id != member.id &&
              mapped.every((existing) => existing.id != codeMember.id)) {
            mapped.insert(0, codeMember);
          }
        }
      }

      searchResults.assignAll(mapped);
      for (final result in mapped) {
        memberCache[result.id] = result;
      }
    } catch (e) {
      errorMessage.value = 'Search failed, please try again';
      debugPrint('RecoveryLineageController::searchUsers error: $e');
    } finally {
      isSearching.value = false;
    }
  }

  Future<void> connectViaLinkCode(String code) async {
    final member = currentMember.value;
    if (member == null) return;

    try {
      final targetProfile = await _firestoreService.getUserByLinkCode(code);
      if (targetProfile == null) {
        errorMessage.value = 'No member found for that lineage link code';
        return;
      }

      final target = LineageMember.fromMap(
        targetProfile,
        id: targetProfile['uid']?.toString() ?? '',
        role: LineageRole.ancestor,
      );
      await sendSponsorRequest(target);
    } catch (e) {
      errorMessage.value = 'Unable to connect with link code';
      debugPrint('RecoveryLineageController::connectViaLinkCode error: $e');
    }
  }

  LineageMember? _firstWhereOrNull(
    Iterable<LineageMember> list,
    String memberId,
  ) {
    for (final m in list) {
      if (m.id == memberId) return m;
    }
    return null;
  }
}

class _StoredPlacement {
  _StoredPlacement({
    required this.memberId,
    required this.displayName,
    required this.placement,
    required this.roleLabel,
    this.photoUrl,
    this.email,
  });

  final String memberId;
  final String displayName;
  final String roleLabel;
  final ManualPlacement placement;
  final String? photoUrl;
  final String? email;

  Map<String, dynamic> toMap() => {
        'memberId': memberId,
        'displayName': displayName,
        'roleLabel': roleLabel,
        'placement': placement.name,
        if (photoUrl != null) 'photoUrl': photoUrl,
        if (email != null) 'email': email,
      };

  static _StoredPlacement? fromMap(Map<String, dynamic>? map) {
    if (map == null) return null;
    final placementRaw = (map['placement'] ?? '').toString();
    ManualPlacement? placement;
    switch (placementRaw) {
      case 'ancestor':
        placement = ManualPlacement.ancestor;
        break;
      case 'sponsee':
        placement = ManualPlacement.sponsee;
        break;
      case 'sibling':
        placement = ManualPlacement.sibling;
        break;
      default:
        placement = null;
    }
    if (placement == null) return null;

    final memberId = (map['memberId'] ?? '').toString();
    if (memberId.isEmpty) return null;

    return _StoredPlacement(
      memberId: memberId,
      displayName: (map['displayName'] ?? 'Community Member').toString(),
      placement: placement,
      roleLabel: (map['roleLabel'] ?? '').toString(),
      photoUrl: map['photoUrl']?.toString(),
      email: map['email']?.toString(),
    );
  }

  factory _StoredPlacement.fromMember(
    LineageMember member,
    ManualPlacement placement,
    String subtitle,
  ) {
    return _StoredPlacement(
      memberId: member.id,
      displayName: member.displayName,
      placement: placement,
      roleLabel: subtitle,
      photoUrl: member.photoUrl,
      email: member.email,
    );
  }
}
