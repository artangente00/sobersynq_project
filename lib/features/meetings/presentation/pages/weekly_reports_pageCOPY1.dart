import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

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
      appBar: AppBar(title: const Text('Weekly Reports')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: q,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          final docs = snap.data?.docs ?? const [];
          if (docs.isEmpty) {
            return const Center(child: Text('No reports yet.'));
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
                leading: const Icon(Icons.picture_as_pdf),
                title: Text('Attendance – $weekId'),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (createdAt != null)
                      Text('Generated: ${df.format(createdAt)}'),
                    Text('Size: $sizeKb KB'),
                    Text(
                      'SHA-256: $sha',
                      style: const TextStyle(fontFamily: 'monospace'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                trailing: FilledButton.tonalIcon(
                  icon: const Icon(Icons.link),
                  label: const Text('Open'),
                  onPressed: url.isEmpty
                      ? null
                      : () async {
                          final ok = await canLaunchUrl(Uri.parse(url));
                          if (ok) {
                            await launchUrl(
                              Uri.parse(url),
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
