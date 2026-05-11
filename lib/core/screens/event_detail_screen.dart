import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/event_model.dart';
import '../../models/message_model.dart';
import '../../services/event_service.dart';
import '../../services/message_service.dart';
import '../../services/rsvp_service.dart';
import '../../widgets/rsvp_button_row.dart';
import 'guest_list_screen.dart';
import 'photo_gallery_screen.dart';

class EventDetailScreen extends StatefulWidget {
  final EventModel event;
  final String userId;
  final String userName;

  const EventDetailScreen({
    super.key,
    required this.event,
    required this.userId,
    required this.userName,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final _msgCtrl = TextEditingController();
  final _msgSvc = MessageService();
  final _rsvpSvc = RsvpService();
  final _eventSvc = EventService();

  void _sendMsg() {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) {
      return;
    }

    _msgSvc.sendMessage(widget.event.id, widget.userId, widget.userName, text);
    _msgCtrl.clear();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final settings = e.rsvpSettings;
    final isHost = e.hostId == widget.userId;

    return Scaffold(
      backgroundColor: const Color(0xFFFDF8EF),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            stretch: true,
            backgroundColor: const Color(0xFFFDF8EF),
            foregroundColor: Colors.white,
            actions: [
              if (isHost)
                IconButton(
                  tooltip: 'Delete event',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _deleteEvent,
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  e.coverImageUrl != null
                      ? Image.network(e.coverImageUrl!, fit: BoxFit.cover)
                      : Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF2C3E50), Color(0xFF4CA1AF)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                  Container(color: Colors.black.withValues(alpha: 0.22)),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Transform.translate(
              offset: const Offset(0, -12),
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFFDF8EF),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 26, 18, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.title,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF171717),
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _metaRow(Icons.calendar_today, DateFormat('EEE, MMM d • h:mm a').format(e.date)),
                      _metaRow(Icons.location_on, e.location),
                      _metaRow(Icons.person, 'Hosted by ${e.hostName}'),
                      _metaRow(
                        Icons.palette_outlined,
                        '${e.eventStyle} style${e.isPublic ? ' • Public event' : ' • Private event'}',
                      ),
                      const SizedBox(height: 14),
                      Text(
                        e.description,
                        style: const TextStyle(
                          color: Color(0xFF4E4B45),
                          height: 1.5,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE8DDCF)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'RSVP',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            const SizedBox(height: 10),
                            RsvpButtonRow(
                              eventId: e.id,
                              userId: widget.userId,
                              userName: widget.userName,
                              allowMaybe: settings.allowMaybeRsvp,
                              useIcons: settings.rsvpButtonStyle == 'icons',
                              onRsvp: (status) =>
                                  _rsvpSvc.setRsvp(e.id, widget.userId, widget.userName, status),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              settings.allowMaybeRsvp
                                  ? '${e.goingCount} going · ${e.maybeCount} maybe'
                                  : '${e.goingCount} going',
                              style: const TextStyle(color: Color(0xFF6A665F), fontSize: 13),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Style: ${settings.rsvpButtonStyle == 'icons' ? 'Icons' : 'Text'}'
                              '  |  Plus ones: ${settings.plusOnes}'
                              '  |  Capacity: ${settings.maxCapacity?.toString() ?? 'Unlimited'}',
                              style: const TextStyle(
                                color: Color(0xFF8A8478),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _actionBtn(
                            Icons.people,
                            'Guests',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => GuestListScreen(eventId: e.id)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          _actionBtn(
                            Icons.photo_library,
                            'Photos',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => PhotoGalleryScreen(eventId: e.id)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Messages',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1C1C1C),
                        ),
                      ),
                      const SizedBox(height: 10),
                      StreamBuilder<List<MessageModel>>(
                        stream: _msgSvc.getMessages(e.id),
                        builder: (ctx, snap) {
                          final msgs = snap.data ?? [];
                          if (msgs.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'No messages yet. Start the vibe.',
                                style: TextStyle(color: Color(0xFF8C857A)),
                              ),
                            );
                          }

                          return Column(
                            children: msgs
                                .map(
                                  (m) => Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: const Color(0xFFE8DDCF)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          m.senderName,
                                          style: const TextStyle(
                                            color: Color(0xFF4A3D2F),
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          m.text,
                                          style: const TextStyle(color: Color(0xFF242424)),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _msgCtrl,
                              decoration: InputDecoration(
                                hintText: 'Write a message...',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  borderSide: const BorderSide(color: Color(0xFFE8DDCF)),
                                ),
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          CircleAvatar(
                            backgroundColor: const Color(0xFF111111),
                            child: IconButton(
                              icon: const Icon(Icons.send, color: Colors.white, size: 18),
                              onPressed: _sendMsg,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteEvent() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Event'),
        content: const Text('Are you sure you want to delete this event? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await _eventSvc.deleteEvent(widget.event.id);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event deleted')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete event')),
      );
    }
  }

  Widget _metaRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF5E5549)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Color(0xFF5E5549), fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE8DDCF)),
            ),
            child: Column(
              children: [
                Icon(icon, color: const Color(0xFF3A3328)),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF3A3328),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
