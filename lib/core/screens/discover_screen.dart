import 'package:flutter/material.dart';

import '../../models/event_model.dart';
import '../../services/event_service.dart';
import 'create_event_screen.dart';
import 'event_calendar_screen.dart';
import 'event_detail_screen.dart';

class DiscoverScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const DiscoverScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _eventSvc = EventService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4B60D4), Color(0xFF7B3F80), Color(0xFF0D0E15), Color(0xFF06070B)],
            stops: [0, 0.2, 0.45, 0.7],
          ),
        ),
        child: SafeArea(
          child: StreamBuilder<List<EventModel>>(
            stream: _eventSvc.getEvents(),
            builder: (context, snap) {
              final all = snap.data ?? const <EventModel>[];
              final publicEvents = all.where((e) => e.isPublic).toList();
              final nyc = publicEvents.where((e) {
                final loc = e.location.toLowerCase();
                return loc.contains('new york') || loc.contains('nyc');
              }).toList();
              final la = publicEvents.where((e) {
                final loc = e.location.toLowerCase();
                return loc.contains('los angeles') || loc.contains(' la');
              }).toList();

              final fallback = publicEvents.take(8).toList();
              final nycFeed = nyc.isEmpty ? fallback : nyc;
              final laFeed = la.isEmpty ? fallback.reversed.toList() : la;

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                      child: Row(
                        children: [
                          const Text(
                            'Discover',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 46 / 2),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: Colors.white.withValues(alpha: 0.08),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                            ),
                            child: Row(
                              children: const [
                                Icon(Icons.near_me, color: Colors.white, size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'My location',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18),
                                ),
                                SizedBox(width: 4),
                                Icon(Icons.expand_more, color: Colors.white70),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _sectionHeader('Trending in NYC', 'Public events you can crash'),
                  _eventCarousel(nycFeed),
                  _sectionHeader('Trending in LA', 'Public events you can crash'),
                  _eventCarousel(laFeed),
                  const SliverToBoxAdapter(child: SizedBox(height: 88)),
                ],
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 72,
          decoration: const BoxDecoration(
            color: Colors.black,
            border: Border(top: BorderSide(color: Color(0x22FFFFFF))),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(icon: Icons.home_rounded, onTap: () => Navigator.pop(context)),
              _navItem(
                icon: Icons.calendar_today_outlined,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EventCalendarScreen(
                      userId: widget.userId,
                      userName: widget.userName,
                    ),
                  ),
                ),
              ),
              _navItem(
                icon: Icons.add_box_rounded,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CreateEventScreen(
                      userId: widget.userId,
                      userName: widget.userName,
                    ),
                  ),
                ),
              ),
              _navItem(
                icon: Icons.public_outlined,
                selected: true,
                onTap: () {},
              ),
              _navItem(icon: Icons.account_circle, onTap: () {}),
            ],
          ),
        ),
      ),
    );
  }

  SliverToBoxAdapter _sectionHeader(String title, String subtitle) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 42 / 2),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.68), fontSize: 32 / 2),
            ),
          ],
        ),
      ),
    );
  }

  SliverToBoxAdapter _eventCarousel(List<EventModel> events) {
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 430,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: events.length.clamp(0, 8),
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (_, i) {
            final e = events[i];
            return _discoverCard(e);
          },
        ),
      ),
    );
  }

  Widget _discoverCard(EventModel e) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EventDetailScreen(
            event: e,
            userId: widget.userId,
            userName: widget.userName,
          ),
        ),
      ),
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        width: 330,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: e.coverImageUrl != null && e.coverImageUrl!.isNotEmpty
                      ? Image.network(e.coverImageUrl!, fit: BoxFit.cover)
                      : Image.asset('assets/images/soberevents.png', fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                e.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 40 / 2),
              ),
              const SizedBox(height: 6),
              Text(
                '${_shortWeekday(e.date)} ${_hourChip(e.date)} · ${e.location}',
                style: const TextStyle(color: Color(0xFF212121), fontWeight: FontWeight.w600, fontSize: 31 / 2),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                e.description.isEmpty ? 'Public event' : e.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF2E2E2E), fontSize: 32 / 2),
              ),
              const Spacer(),
              Row(
                children: const [
                  Icon(Icons.star_border, color: Colors.black, size: 26),
                  SizedBox(width: 6),
                  Text('Interested', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 18)),
                  Spacer(),
                  Icon(Icons.reply, color: Colors.black, size: 22),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortWeekday(DateTime d) {
    const names = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return names[d.weekday % 7];
  }

  String _hourChip(DateTime d) {
    final h = d.hour == 0 ? 12 : (d.hour > 12 ? d.hour - 12 : d.hour);
    final ampm = d.hour >= 12 ? 'pm' : 'am';
    return '$h$ampm';
  }

  Widget _navItem({
    required IconData icon,
    required VoidCallback onTap,
    bool selected = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: 56,
        height: 56,
        decoration: selected
            ? const BoxDecoration(color: Colors.white, shape: BoxShape.circle)
            : null,
        child: Icon(
          icon,
          size: 30,
          color: selected ? Colors.black : Colors.white70,
        ),
      ),
    );
  }
}

