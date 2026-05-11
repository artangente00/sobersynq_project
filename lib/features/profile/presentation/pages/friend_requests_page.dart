import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../core/widgets/app_cached_image.dart';

class FriendRequestsPage extends StatelessWidget {
  const FriendRequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<FirebaseAuthService>();
    final firestore = Get.find<FirestoreService>();
    final user = auth.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(
          child: Text(
            'Sign in to view friend requests.',
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: UiScale.s(20),
          ),
          onPressed: Get.back,
        ),
        title: Text(
          'Friend Requests',
          style: AppTheme.headingMedium.copyWith(
            color: Colors.white,
            fontSize: UiScale.s(18),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: StreamBuilder(
        stream: firestore.streamFriendRequests(user.uid, limit: 100),
        builder: (context, reqSnap) {
          if (reqSnap.hasError) return _errorState();
          if (reqSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final reqDocs = reqSnap.data?.docs ?? [];
          if (reqDocs.isNotEmpty) {
            final docs = reqDocs.toList()
              ..sort((a, b) {
                final aTs = (a.data()['createdAt'] as Timestamp?);
                final bTs = (b.data()['createdAt'] as Timestamp?);
                final aMs = aTs?.millisecondsSinceEpoch ?? 0;
                final bMs = bTs?.millisecondsSinceEpoch ?? 0;
                return bMs.compareTo(aMs);
              });

            return _buildList(
              docs.map(
                (doc) => _RequestData(
                  fromUid: doc.data()['fromUid'] as String? ?? '',
                  fromName: (doc.data()['fromName'] ?? 'Someone').toString(),
                  fromPhotoUrl: (doc.data()['fromPhotoUrl'] ?? '').toString(),
                  createdAt: doc.data()['createdAt'],
                ),
              ),
              firestore,
              user,
            );
          }

          // Fallback to notifications
          return StreamBuilder(
            stream: firestore.streamFriendRequestNotifications(
              user.uid,
              limit: 100,
            ),
            builder: (context, notifSnap) {
              if (notifSnap.hasError) return _errorState();
              if (notifSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final notifDocs = notifSnap.data?.docs ?? [];
              if (notifDocs.isEmpty) return _emptyState();

              final items = notifDocs.map((doc) {
                final data = doc.data();
                final dataMap =
                    (data['data'] as Map<String, dynamic>?) ??
                    <String, dynamic>{};

                final fromUid = dataMap['fromUid']?.toString() ?? '';
                final fromName = (dataMap['fromName'] ?? data['title'] ?? '')
                    .toString();

                if (fromUid.isEmpty || fromName.isEmpty) return null;

                return _RequestData(
                  fromUid: fromUid,
                  fromName: fromName,
                  fromPhotoUrl: (data['fromPhotoUrl'] ?? '').toString(),
                  createdAt: data['createdAt'],
                  notificationId: doc.id,
                );
              }).whereType<_RequestData>();

              final sorted = items.toList()
                ..sort((a, b) {
                  final aTs = (a.createdAt as Timestamp?);
                  final bTs = (b.createdAt as Timestamp?);
                  final aMs = aTs?.millisecondsSinceEpoch ?? 0;
                  final bMs = bTs?.millisecondsSinceEpoch ?? 0;
                  return bMs.compareTo(aMs);
                });

              return _buildList(sorted, firestore, user);
            },
          );
        },
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Text(
        'No friend requests',
        style: AppTheme.bodyMedium.copyWith(
          color: AppTheme.textSecondary,
          fontSize: UiScale.s(14),
        ),
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Text(
        'Could not load requests. Please try again.',
        style: AppTheme.bodyMedium.copyWith(
          color: AppTheme.textSecondary,
          fontSize: UiScale.s(14),
        ),
      ),
    );
  }

  Widget _buildList(
    Iterable<_RequestData> requests,
    FirestoreService firestore,
    dynamic user,
  ) {
    final list = requests.where((r) => r.fromUid.isNotEmpty).toList();
    if (list.isEmpty) return _emptyState();

    if (!list.any((item) => _needsNameLookup(item.fromName))) {
      return _buildRequestListView(list, firestore, user);
    }

    return FutureBuilder<List<_RequestData>>(
      future: _resolveRequestNames(list, firestore),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            snapshot.data == null) {
          return _buildRequestListView(list, firestore, user);
        }
        final resolved = snapshot.data ?? list;
        return _buildRequestListView(resolved, firestore, user);
      },
    );
  }

  String _friendlyTime(dynamic createdAt) {
    if (createdAt is Timestamp) {
      final dt = createdAt.toDate();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';
      return '${(diff.inDays / 7).floor()}w ago';
    }
    return '';
  }

  ListView _buildRequestListView(
    List<_RequestData> list,
    FirestoreService firestore,
    dynamic user,
  ) {
    return ListView.separated(
      padding: EdgeInsets.all(UiScale.s(16)),
      itemCount: list.length,
      separatorBuilder: (_, __) => SizedBox(height: UiScale.s(12)),
      itemBuilder: (context, index) {
        final item = list[index];
        final displayName = _cleanRequestName(item.fromName);

        return _FriendRequestTile(
          name: displayName,
          subtitle: 'Requested ${_friendlyTime(item.createdAt)}',
          photoUrl: item.fromPhotoUrl,
          onConfirm: () async {
            await firestore.acceptFriendRequest(
              currentUid: user.uid,
              fromUid: item.fromUid,
              fromName: displayName,
              fromPhotoUrl: item.fromPhotoUrl,
              currentName: user.displayName ?? 'You',
              currentPhotoUrl: user.photoURL,
            );
            if (item.notificationId != null) {
              await firestore.deleteNotification(item.notificationId!);
            }
          },
          onDelete: () async {
            await firestore.declineFriendRequest(
              currentUid: user.uid,
              fromUid: item.fromUid,
            );
            if (item.notificationId != null) {
              await firestore.deleteNotification(item.notificationId!);
            }
          },
        );
      },
    );
  }

  Future<List<_RequestData>> _resolveRequestNames(
    List<_RequestData> list,
    FirestoreService firestore,
  ) async {
    final missingUids = list
        .where((item) => _needsNameLookup(item.fromName))
        .map((item) => item.fromUid)
        .where((uid) => uid.isNotEmpty)
        .toSet();

    if (missingUids.isEmpty) {
      return list
          .map(
            (item) => item.copyWith(fromName: _cleanRequestName(item.fromName)),
          )
          .toList();
    }

    final nameMap = <String, String>{};
    for (final uid in missingUids) {
      try {
        final profile = await firestore.getUserProfile(uid);
        final profileName = (profile?['fullName'] ?? '').toString().trim();
        if (profileName.isNotEmpty) nameMap[uid] = profileName;
      } catch (_) {
        // ignore lookup failures; fallback below
      }
    }

    return list
        .map(
          (item) => item.copyWith(
            fromName: _cleanRequestName(item.fromName, nameMap[item.fromUid]),
          ),
        )
        .toList();
  }

  bool _needsNameLookup(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return true;
    final lower = trimmed.toLowerCase();
    return lower == 'new friend request';
  }

  String _cleanRequestName(String name, [String? resolved]) {
    final resolvedName = (resolved ?? '').trim();
    if (resolvedName.isNotEmpty) return resolvedName;

    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'new friend request') {
      return 'Someone';
    }
    return trimmed;
  }
}

class _FriendRequestTile extends StatelessWidget {
  const _FriendRequestTile({
    required this.name,
    required this.subtitle,
    required this.photoUrl,
    required this.onConfirm,
    required this.onDelete,
  });

  final String name;
  final String subtitle;
  final String photoUrl;
  final VoidCallback onConfirm;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(14),
        vertical: UiScale.s(12),
      ),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.8),
        borderRadius: BorderRadius.circular(UiScale.s(14)),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
          width: UiScale.s(1),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: UiScale.s(56),
            height: UiScale.s(56),
            decoration: BoxDecoration(
              color: Colors.grey.shade700,
              shape: BoxShape.circle,
            ),
            child: photoUrl.isNotEmpty
                ? AppCircularCachedImage(
                    imageUrl: photoUrl,
                    size: UiScale.s(56),
                    errorWidget: Icon(
                      Icons.person,
                      color: Colors.white,
                      size: UiScale.s(22),
                    ),
                  )
                : Icon(Icons.person, color: Colors.white, size: UiScale.s(22)),
          ),
          SizedBox(width: UiScale.s(14)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: UiScale.s(17),
                  ),
                ),
                SizedBox(height: UiScale.s(4)),
                Text(
                  subtitle,
                  style: AppTheme.caption.copyWith(
                    color: AppTheme.textSecondary,
                    fontSize: UiScale.s(13),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: UiScale.s(12)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                height: UiScale.s(40),
                child: ElevatedButton(
                  onPressed: onConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                    padding: EdgeInsets.symmetric(
                      horizontal: UiScale.s(16),
                      vertical: UiScale.s(10),
                    ),
                    minimumSize: Size(UiScale.s(110), UiScale.s(40)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(UiScale.s(12)),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Confirm',
                    style: TextStyle(fontSize: UiScale.s(14)),
                  ),
                ),
              ),
              SizedBox(height: UiScale.s(8)),
              SizedBox(
                height: UiScale.s(40),
                child: OutlinedButton(
                  onPressed: onDelete,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: Colors.white.withOpacity(0.45),
                      width: UiScale.s(1.1),
                    ),
                    foregroundColor: AppTheme.textPrimary,
                    padding: EdgeInsets.symmetric(
                      horizontal: UiScale.s(16),
                      vertical: UiScale.s(10),
                    ),
                    minimumSize: Size(UiScale.s(110), UiScale.s(40)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(UiScale.s(12)),
                    ),
                  ),
                  child: Text(
                    'Delete',
                    style: TextStyle(fontSize: UiScale.s(14)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RequestData {
  _RequestData({
    required this.fromUid,
    required this.fromName,
    required this.fromPhotoUrl,
    required this.createdAt,
    this.notificationId,
  });

  final String fromUid;
  final String fromName;
  final String fromPhotoUrl;
  final dynamic createdAt;
  final String? notificationId;

  _RequestData copyWith({
    String? fromUid,
    String? fromName,
    String? fromPhotoUrl,
    dynamic createdAt,
    String? notificationId,
  }) {
    return _RequestData(
      fromUid: fromUid ?? this.fromUid,
      fromName: fromName ?? this.fromName,
      fromPhotoUrl: fromPhotoUrl ?? this.fromPhotoUrl,
      createdAt: createdAt ?? this.createdAt,
      notificationId: notificationId ?? this.notificationId,
    );
  }
}
