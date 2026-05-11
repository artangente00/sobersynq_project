import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/utils/ui_scale.dart';

class WeeklyReportsPage extends StatelessWidget {
  const WeeklyReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final q = FirebaseFirestore.instance
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .limit(52) // last year
        .snapshots();

    final df = DateFormat('MMM d, yyyy – h:mm a');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Weekly Reports',
          style: TextStyle(fontSize: UiScale.s(16)),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: q,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(UiScale.s(16)),
                child: Text(
                  'Error: ${snap.error}',
                  style: TextStyle(fontSize: UiScale.s(13.5)),
                ),
              ),
            );
          }

          final docs = snap.data?.docs ?? const [];
          if (docs.isEmpty) {
            return Center(
              child: Text(
                'No reports yet.',
                style: TextStyle(fontSize: UiScale.s(14)),
              ),
            );
          }

          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final d = docs[i].data();
              final weekId = docs[i].id; // e.g. 2025-W46
              final createdAt = (d['createdAt'] as Timestamp?)?.toDate();
              final sha = (d['sha256'] ?? '').toString();
              final url = (d['signedUrl'] ?? '').toString();
              final sizeBytes = (d['sizeBytes'] as num?)?.toInt() ?? 0;
              final sizeKb = (sizeBytes / 1024).toStringAsFixed(1);

              return ListTile(
                contentPadding: EdgeInsets.symmetric(
                  horizontal: UiScale.s(16),
                  vertical: UiScale.s(6),
                ),
                leading: Icon(Icons.picture_as_pdf, size: UiScale.s(22)),
                title: Text(
                  'Attendance – $weekId',
                  style: TextStyle(
                    fontSize: UiScale.s(14.5),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Padding(
                  padding: EdgeInsets.only(top: UiScale.s(2)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (createdAt != null)
                        Text(
                          'Generated: ${df.format(createdAt)}',
                          style: TextStyle(fontSize: UiScale.s(12.5)),
                        ),
                      SizedBox(height: UiScale.s(2)),
                      Text(
                        'Size: $sizeKb KB',
                        style: TextStyle(fontSize: UiScale.s(12.5)),
                      ),
                      SizedBox(height: UiScale.s(2)),
                      Text(
                        'SHA-256: $sha',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: UiScale.s(11.5),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                trailing: FilledButton.tonalIcon(
                  icon: Icon(Icons.link, size: UiScale.s(18)),
                  label: Text(
                    'Open',
                    style: TextStyle(fontSize: UiScale.s(13.5)),
                  ),
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.symmetric(
                      horizontal: UiScale.s(12),
                      vertical: UiScale.s(10),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(UiScale.s(12)),
                    ),
                  ),
                  onPressed: url.isEmpty
                      ? null
                      : () async {
                          final uri = Uri.parse(url);
                          final ok = await canLaunchUrl(uri);
                          if (ok) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
