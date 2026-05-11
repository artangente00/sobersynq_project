import 'package:flutter/material.dart';

import '../../models/rsvp_model.dart';
import '../../services/rsvp_service.dart';

class GuestListScreen extends StatelessWidget {
  final String eventId;

  const GuestListScreen({super.key, required this.eventId});

  Color _statusColor(RsvpStatus s) => switch (s) {
        RsvpStatus.going => const Color(0xFF2A7D4F),
        RsvpStatus.maybe => const Color(0xFF9A6A1E),
        RsvpStatus.notGoing => const Color(0xFF9D2D2D),
      };

  String _statusLabel(RsvpStatus s) => switch (s) {
        RsvpStatus.going => 'Going',
        RsvpStatus.maybe => 'Maybe',
        RsvpStatus.notGoing => 'Not Going',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8EF),
      appBar: AppBar(
        title: const Text('Guest List'),
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFF1B1B1B),
      ),
      body: StreamBuilder<List<RsvpModel>>(
        stream: RsvpService().getRsvps(eventId),
        builder: (ctx, snap) {
          final guests = snap.data ?? [];
          if (guests.isEmpty) {
            return const Center(
              child: Text('No RSVPs yet', style: TextStyle(color: Color(0xFF7B7368))),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: guests.length,
            itemBuilder: (ctx, i) {
              final g = guests[i];

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE9DFD2)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFF2EBDD),
                    child: Text(
                      g.displayName[0].toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF2D2A25),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(g.displayName, style: const TextStyle(color: Color(0xFF272727))),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusColor(g.status).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _statusColor(g.status).withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      _statusLabel(g.status),
                      style: TextStyle(color: _statusColor(g.status), fontSize: 12),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
