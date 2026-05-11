import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:sober_synq/models/event_model.dart';
import 'package:sober_synq/screens/create_event_screen.dart';
import 'package:sober_synq/screens/discover_screen.dart';
import 'package:sober_synq/screens/event_calendar_screen.dart';
import 'package:sober_synq/screens/event_detail_screen.dart';
import 'package:sober_synq/screens/send_card_screen.dart';
import 'package:sober_synq/features/sober_signal/presentation/pages/sober_signal_page.dart';
import 'package:sober_synq/services/event_service.dart';
import 'package:sober_synq/widgets/event_card.dart';

class HomeScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const HomeScreen({super.key, required this.userId, required this.userName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _filterIndex = 0;
  int _bottomNavIndex = 0;

  @override
  Widget build(BuildContext context) {
    final svc = EventService();

    return Scaffold(
      backgroundColor: const Color(0xFF07080E),
      body: StreamBuilder<List<EventModel>>(
        stream: svc.getEvents(),
        builder: (ctx, snap) {
          final events = snap.data ?? [];
          final now = DateTime.now();

          final upcoming = events.where((e) => e.date.isAfter(now)).toList();
          final hosting = events.where((e) => e.hostId == widget.userId).toList();
          final openInvite = events.where((e) => e.isPublic).toList();

          final shown = switch (_filterIndex) {
            1 => hosting,
            2 => openInvite,
            _ => upcoming,
          };

          return Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/icons/event_background.png',
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xAA2D1B45),
                        Color(0xA06C2A4D),
                        Color(0xB0331733),
                        Color(0xE00A0B11),
                      ],
                      stops: [0.0, 0.28, 0.55, 1.0],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: CustomScrollView(
                  slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Spacer(),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Hey ${widget.userName},',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 26,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'ready to make plans?',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 26,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'What shall we do this week?',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                SizedBox(width: 118, child: _pill('Upcoming', upcoming.length, 0)),
                                const SizedBox(width: 10),
                                SizedBox(width: 112, child: _pill('Hosting', hosting.length, 1)),
                                const SizedBox(width: 10),
                                SizedBox(width: 96, child: _pill('All', openInvite.length, 2)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          _actionCard(
                            title: 'New Event',
                            subtitle: 'Collect RSVPs',
                            leftIconAsset: 'assets/icons/event_icon_plus_cropped.png',
                            rightArtAsset: 'assets/icons/event_icon_new.png',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CreateEventScreen(
                                  userId: widget.userId,
                                  userName: widget.userName,
                                ),
                              ),
                            ),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF3F1D53), Color(0xFF7E3755)],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _actionCard(
                            title: 'Send a Card',
                            subtitle: 'Share the love',
                            leftIconAsset: 'assets/icons/event_icon_heart_cropped.png',
                            rightArtAsset: 'assets/icons/event_icon_card.png',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SendCardScreen(userName: widget.userName),
                              ),
                            ),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2D1D45), Color(0xFF51203A)],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _actionCard(
                            title: 'Sober Signal',
                            subtitle: 'Crowd SOS',
                            leftIconAsset: 'assets/icons/event_icon_plus_cropped.png',
                            rightArtAsset: 'assets/icons/event_icon_new.png',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SoberSignalPage(),
                              ),
                            ),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1E1C19), Color(0xFF2A241F)],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: Text(
                              'No events yet, let\'s get started!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Center(
                            child: _createPill(
                              label: 'Create',
                              onTap: () => _openCreateOptionsSheet(),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (shown.isEmpty && snap.connectionState == ConnectionState.done && !snap.hasError)
                            Column(
                              children: [
                                const SizedBox(height: 6),
                              ],
                            ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  if (snap.connectionState == ConnectionState.waiting)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else if (snap.hasError)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          children: [
                            Text(
                              'Could not load events\n${snap.error}',
                              style: const TextStyle(color: Colors.white70),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            _createPill(
                              label: 'Create',
                              onTap: () => _openCreateOptionsSheet(),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (shown.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                      sliver: SliverList.builder(
                        itemCount: shown.length,
                      itemBuilder: (ctx, i) => EventCard(
                        event: shown[i],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EventDetailScreen(
                              event: shown[i],
                              userId: widget.userId,
                              userName: widget.userName,
                            ),
                          ),
                        ),
                      ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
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
              _navItem(icon: Icons.home_rounded, index: 0),
              _navItem(icon: Icons.calendar_today_outlined, index: 1, dot: true),
              _navItem(icon: Icons.add_box_rounded, index: 2),
              _navItem(icon: Icons.public_outlined, index: 3, dot: true),
              _navItem(icon: Icons.account_circle, index: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required IconData icon,
    required int index,
    bool dot = false,
  }) {
    final selected = _bottomNavIndex == index;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () {
        setState(() => _bottomNavIndex = index);
        if (index == 2) {
          _openQuickAddSheet();
          return;
        }
        if (index == 1) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EventCalendarScreen(
                userId: widget.userId,
                userName: widget.userName,
              ),
            ),
          );
          return;
        }
        if (index == 3) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DiscoverScreen(
                userId: widget.userId,
                userName: widget.userName,
              ),
            ),
          );
          return;
        }
        if (index != 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Coming soon')),
          );
        }
      },
      child: SizedBox(
        width: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? Colors.white : Colors.white70,
              size: 28,
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 6,
              child: dot
                  ? Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFF3B5F),
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _smallBtn(IconData icon) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Icon(icon, color: Colors.white, size: 22),
    );
  }

  Future<void> _openQuickAddSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              _quickAddTile(
                title: 'New event',
                subtitle: 'Collect RSVPs',
                gradient: const LinearGradient(
                  colors: [Color(0xFF26365F), Color(0xFF3D275C), Color(0xFF5A2D35)],
                ),
                trailing: const Icon(Icons.emoji_emotions, color: Colors.white70, size: 34),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CreateEventScreen(
                        userId: widget.userId,
                        userName: widget.userName,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              _quickAddTile(
                title: 'Send a card',
                subtitle: null,
                gradient: const LinearGradient(
                  colors: [Color(0xFF121318), Color(0xFF0E1118)],
                ),
                trailing: const Icon(Icons.mark_email_unread_outlined, color: Colors.white70, size: 32),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SendCardScreen(userName: widget.userName),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openCreateOptionsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              _quickAddTile(
                title: 'Create from scratch',
                subtitle: 'Start with a blank event',
                gradient: const LinearGradient(
                  colors: [Color(0xFF3A2B5D), Color(0xFF6A375E)],
                ),
                trailing: const Icon(Icons.edit, color: Colors.white70, size: 30),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CreateEventScreen(
                        userId: widget.userId,
                        userName: widget.userName,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              _quickAddTile(
                title: 'Browse events',
                subtitle: 'See your created events',
                gradient: const LinearGradient(
                  colors: [Color(0xFF242335), Color(0xFF402746)],
                ),
                trailing:
                    const Text('🔮', style: TextStyle(fontSize: 24)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EventCalendarScreen(
                        userId: widget.userId,
                        userName: widget.userName,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickAddTile({
    required String title,
    required LinearGradient gradient,
    required VoidCallback onTap,
    String? subtitle,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        width: double.infinity,
        height: 90,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 34 / 2,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 15,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  Widget _pill(String text, int count, int index) {
    final selected = _filterIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _filterIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: selected
                ? [Colors.white.withValues(alpha: 0.26), Colors.white.withValues(alpha: 0.08)]
                : [Colors.white.withValues(alpha: 0.12), Colors.white.withValues(alpha: 0.05)],
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? const Color(0xFFEEB46C) : Colors.white.withValues(alpha: 0.22),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFFFFC26B).withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleIcon(IconData icon) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        color: Colors.white.withValues(alpha: 0.08),
      ),
      child: Icon(icon, color: Colors.white, size: 23),
    );
  }

  Widget _actionCard({
    required String title,
    required String subtitle,
    required String leftIconAsset,
    required String rightArtAsset,
    required VoidCallback onTap,
    required LinearGradient gradient,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(26),
      child: Container(
        height: 96,
        padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFE9B06A).withValues(alpha: 0.55)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFC26B).withValues(alpha: 0.35),
                blurRadius: 16,
                spreadRadius: 1,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 22,
                offset: const Offset(0, 12),
              ),
            ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: const SizedBox.shrink(),
            ),
            Positioned.fill(
              child: const SizedBox.shrink(),
            ),
            Row(
              children: [
                SizedBox(
                  width: 58,
                  height: 58,
                  child: Center(
                    child: Transform.translate(
                      offset: const Offset(0, 1),
                      child: Image.asset(
                        leftIconAsset,
                        width: 44,
                        height: 44,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 120,
                  height: 120,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Transform.translate(
                      offset: const Offset(12, -12),
                      child: Transform.rotate(
                        angle: -0.18,
                        child: Image.asset(
                          rightArtAsset,
                          width: 112,
                          height: 112,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _createPill({required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 220,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0x66FFFFFF),
              Color(0x33FFFFFF),
              Color(0x22FFFFFF),
            ],
          ),
          border: Border.all(color: const Color(0xFFE9B06A).withValues(alpha: 0.85)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFC26B).withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosterFan extends StatelessWidget {
  const _PosterFan();

  @override
  Widget build(BuildContext context) {
    final cards = [
      _poster(const Color(0xFF304A86), 'NEON'),
      _poster(const Color(0xFF3553B4), 'NIGHT'),
      _poster(const Color(0xFFE8E2D8), 'DANCE PARTY', textColor: Colors.black),
      _poster(const Color(0xFF8EA7E8), 'CORE VIBE', textColor: Colors.black),
      _poster(const Color(0xFF6A4FA8), 'POP'),
    ];

    return SizedBox(
      height: 140,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: const Offset(-115, 14),
            child: Transform.rotate(angle: -0.16, child: cards[0]),
          ),
          Transform.translate(
            offset: const Offset(-58, 8),
            child: Transform.rotate(angle: -0.1, child: cards[1]),
          ),
          cards[2],
          Transform.translate(
            offset: const Offset(58, 8),
            child: Transform.rotate(angle: 0.1, child: cards[3]),
          ),
          Transform.translate(
            offset: const Offset(112, 14),
            child: Transform.rotate(angle: 0.16, child: cards[4]),
          ),
        ],
      ),
    );
  }

  Widget _poster(Color color, String text, {Color textColor = Colors.white}) {
    return Container(
      width: 86,
      height: 114,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 12)],
      ),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w800,
            fontSize: 16,
            height: 1,
          ),
        ),
      ),
    );
  }
}

class EventInspoScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const EventInspoScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<EventInspoScreen> createState() => _EventInspoScreenState();
}

class _EventInspoScreenState extends State<EventInspoScreen> {
  final _rand = math.Random();
  late final PageController _templateController;
  int _templatePage = 0;
  static const String _pexelsKeyB64 =
      'NWE3bzhLMVdWUmtBOUtZZm9ybU5ZeVNCejAyb2N3aFBaN3U0NTFpSFhGWXlLNHJpbHl5c0NIb0o=';
  static const Map<String, String> _themeQuery = {
    'trending': 'trendy party friends',
    'birthday': 'birthday party celebration',
    'chaos': 'game night party fun',
    'chill': 'cozy hangout cafe friends',
    'besties': 'friends night out',
  };

  static const _vibeOptions = [
    _VibeOption(label: 'Birthday', emoji: '\u{1F382}', themeKey: 'birthday'),
    _VibeOption(label: 'Party', emoji: '\u{1F389}', themeKey: 'trending'),
    _VibeOption(label: 'Gamer', emoji: '\u{1F3AE}', themeKey: 'chaos'),
    _VibeOption(label: 'Chill', emoji: '\u{1F343}', themeKey: 'chill'),
    _VibeOption(label: 'Formal', emoji: '\u{1F3A9}', themeKey: 'besties'),
    _VibeOption(label: 'Wedding', emoji: '\u{1F48D}', themeKey: 'birthday'),
    _VibeOption(label: 'Randomize', emoji: '\u{1F389}', isRandom: true),
  ];
  static const _cards = <_InspoCard>[
    _InspoCard(
      title: 'ROOFTOP BIRTHDAY PARTY',
      subtitle: 'Golden hour, candles, and your core crew.',
      vibeTag: 'SUNSET',
      emoji: '\u{1F382}',
      colors: [Color(0xFF5A4DFF), Color(0xFFE35D9A)],
      imageAsset: 'assets/images/background.jpeg',
      theme: 'birthday',
    ),
    _InspoCard(
      title: 'CAKE + CANDLES SOCIAL',
      subtitle: 'Confetti energy and soft light photos.',
      vibeTag: 'BIRTHDAY',
      emoji: '\u{1F389}',
      colors: [Color(0xFF6E5CFF), Color(0xFFFF78B0)],
      imageAsset: 'assets/images/soberevents.png',
      theme: 'birthday',
    ),
    _InspoCard(
      title: 'MOVIE AWARDS NIGHT',
      subtitle: 'Dress code on. Walk in like a winner.',
      vibeTag: 'RED CARPET',
      emoji: '\u{1F3C6}',
      colors: [Color(0xFF111111), Color(0xFF6E4D1F)],
      imageAsset: 'assets/images/HD_Background.jpg',
      theme: 'besties',
    ),
    _InspoCard(
      title: 'BESTIES AFTER DARK',
      subtitle: 'Outfit check, flash pics, and inside jokes.',
      vibeTag: 'NIGHT OUT',
      emoji: '\u{1F57A}',
      colors: [Color(0xFF1C1A34), Color(0xFF6A4EA3)],
      imageAsset: 'assets/images/sobermatch.png',
      theme: 'besties',
    ),
    _InspoCard(
      title: 'SAINT PATRICKS VIBES',
      subtitle: 'Green fits, loud laughs, zero awkward silences.',
      vibeTag: 'LUCKY NIGHT',
      emoji: '\u{2618}\u{FE0F}',
      colors: [Color(0xFF1F7A46), Color(0xFF86C63E)],
      imageAsset: 'assets/images/communitymarket.png',
      theme: 'trending',
    ),
    _InspoCard(
      title: 'WEEKEND TRENDING LINKUP',
      subtitle: 'Fresh looks, high energy, and viral moments.',
      vibeTag: 'TRENDING',
      emoji: '\u{1F525}',
      colors: [Color(0xFF2B7CF9), Color(0xFF47D6C7)],
      imageAsset: 'assets/images/Home3.png',
      theme: 'trending',
    ),
    _InspoCard(
      title: 'HOUSEWARMING RSVP',
      subtitle: 'New keys, cozy corners, and your people.',
      vibeTag: 'HOME',
      emoji: '\u{1F3E0}',
      colors: [Color(0xFF3756D7), Color(0xFF8AB5FF)],
      imageAsset: 'assets/images/sobermarket.png',
      theme: 'chill',
    ),
    _InspoCard(
      title: 'SUNSET PICNIC SOCIAL',
      subtitle: 'Blankets, playlists, and low-pressure hangs.',
      vibeTag: 'GOLDEN HOUR',
      emoji: '\u{1F9FA}',
      colors: [Color(0xFFFF7A4D), Color(0xFFFFC871)],
      imageAsset: 'assets/images/rawrecovery.png',
      theme: 'chill',
    ),
    _InspoCard(
      title: 'GAME NIGHT CLASSIC',
      subtitle: 'Boards, snacks, and healthy competition.',
      vibeTag: 'GAME ON',
      emoji: '\u{1F3B2}',
      colors: [Color(0xFF4C2F9E), Color(0xFF2D8CF0)],
      imageAsset: 'assets/images/soberwork.png',
      theme: 'chaos',
    ),
    _InspoCard(
      title: 'CHAOS TRIVIA THROWDOWN',
      subtitle: 'Fast rounds, loud teams, and no chill.',
      vibeTag: 'CHAOS MODE',
      emoji: '\u{1F412}',
      colors: [Color(0xFF8B2FC9), Color(0xFF2B8BFF)],
      imageAsset: 'assets/images/podcasthub.png',
      theme: 'chaos',
    ),
    _InspoCard(
      title: 'MIDNIGHT MASQUERADE',
      subtitle: 'Dress sharp, glow low, vibes high.',
      vibeTag: 'FORMAL',
      emoji: '\u{1F3A9}',
      colors: [Color(0xFF1B1B2E), Color(0xFF7B4B8D)],
      imageAsset: 'assets/images/HD_Background.jpg',
      theme: 'besties',
    ),
    _InspoCard(
      title: 'COZY LANTERN DINNER',
      subtitle: 'Soft light, warm plates, close friends.',
      vibeTag: 'CHILL',
      emoji: '\u{1F373}',
      colors: [Color(0xFF2D3A2A), Color(0xFFB36A3B)],
      imageAsset: 'assets/images/communitymarket.png',
      theme: 'chill',
    ),
    _InspoCard(
      title: 'ARCADE AFTER HOURS',
      subtitle: 'Retro games, neon glow, late snacks.',
      vibeTag: 'GAMER',
      emoji: '\u{1F3AE}',
      colors: [Color(0xFF3A2B9C), Color(0xFF2BD0F7)],
      imageAsset: 'assets/images/soberwork.png',
      theme: 'chaos',
    ),
  ];

  int _activeVibe = 0;
  int _activeCard = 0;
  final Map<String, List<String>> _themePhotoUrls = {};
  final Map<String, int> _lastCardByTheme = {};
  bool _isLoadingThemePhotos = false;

  @override
  void initState() {
    super.initState();
    _templateController = PageController(viewportFraction: 0.72);
    _pickCardForActiveTheme();
    _loadThemePhotos(_activeThemeKey);
  }

  @override
  void dispose() {
    _templateController.dispose();
    super.dispose();
  }

  String get _activeThemeKey =>
      _vibeOptions[_activeVibe].themeKey ?? 'trending';

  List<int> get _activeThemeCardIndices {
    final idx = <int>[];
    for (var i = 0; i < _cards.length; i++) {
      if (_cards[i].theme == _activeThemeKey) {
        idx.add(i);
      }
    }
    return idx.isEmpty ? List<int>.generate(_cards.length, (i) => i) : idx;
  }

  void _pickCardForActiveTheme({bool random = false}) {
    final indices = _activeThemeCardIndices;
    if (indices.isEmpty) return;
    final themeKey = _activeThemeKey;
    if (!random) {
      _activeCard = indices.first;
      _lastCardByTheme[themeKey] = _activeCard;
      return;
    }
    if (indices.length == 1) {
      _activeCard = indices.first;
      _lastCardByTheme[themeKey] = _activeCard;
      return;
    }
    final previousForTheme = _lastCardByTheme[themeKey];
    final candidates = indices
        .where((idx) => idx != previousForTheme)
        .toList(growable: false);
    final pool = candidates.isEmpty ? indices : candidates;
    _activeCard = pool[_rand.nextInt(pool.length)];
    _lastCardByTheme[themeKey] = _activeCard;
  }

  int _nextDifferent(int current, int upperBound) {
    if (upperBound <= 1) return current;
    var next = _rand.nextInt(upperBound);
    while (next == current) {
      next = _rand.nextInt(upperBound);
    }
    return next;
  }

  void _randomize() {
    setState(() {
      final selectable = _vibeOptions
          .asMap()
          .entries
          .where((e) => !e.value.isRandom)
          .map((e) => e.key)
          .toList(growable: false);
      if (selectable.isEmpty) return;
      final currentIdx = _activeVibe;
      var next = selectable[_rand.nextInt(selectable.length)];
      if (selectable.length > 1 && next == currentIdx) {
        next = selectable[_rand.nextInt(selectable.length)];
      }
      _activeVibe = next;
      _pickCardForActiveTheme(random: true);
      _loadThemePhotos(_activeThemeKey);
    });
  }

  int get _resolvedActiveCardIndex {
    final indices = _activeThemeCardIndices;
    if (indices.contains(_activeCard)) {
      return _activeCard;
    }
    return indices.first;
  }

  String get _pexelsKey {
    try {
      return utf8.decode(base64Decode(_pexelsKeyB64));
    } catch (_) {
      return '';
    }
  }

  Future<void> _loadThemePhotos(String themeKey) async {
    if (_themePhotoUrls[themeKey]?.isNotEmpty == true || _isLoadingThemePhotos) {
      return;
    }
    final key = _pexelsKey.trim();
    if (key.isEmpty) return;
    final query = _themeQuery[themeKey] ?? themeKey;
    _isLoadingThemePhotos = true;
    try {
      final uri = Uri.parse(
        'https://api.pexels.com/v1/search?query=${Uri.encodeQueryComponent(query)}&per_page=24&orientation=portrait',
      );
      final res = await http
          .get(uri, headers: {'Authorization': key})
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final photos = (body['photos'] as List<dynamic>? ?? const []);
      final urls = <String>[];
      for (final p in photos) {
        if (p is! Map<String, dynamic>) continue;
        final src = p['src'];
        if (src is! Map<String, dynamic>) continue;
        final url = (src['large2x'] ?? src['large'] ?? src['medium'] ?? '')
            .toString()
            .trim();
        if (url.isNotEmpty) {
          urls.add(url);
        }
      }
      if (!mounted || urls.isEmpty) return;
      setState(() {
        _themePhotoUrls[themeKey] = urls;
      });
    } catch (_) {
      // Keep bundled images as fallback.
    } finally {
      _isLoadingThemePhotos = false;
    }
  }

  ImageProvider _imageForCard(_InspoCard card) {
    final urls = _themePhotoUrls[card.theme];
    if (urls == null || urls.isEmpty) {
      return AssetImage(card.imageAsset);
    }
    final index = card.title.hashCode.abs() % urls.length;
    return NetworkImage(urls[index]);
  }

  @override
  Widget build(BuildContext context) {
    final active = _cards[_resolvedActiveCardIndex];
    final templateCards = (_activeThemeCardIndices.isEmpty ? _cards : _activeThemeCardIndices.map((idx) => _cards[idx]))
        .toList(growable: false);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/icons/event_background.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xC04E1E5A),
                    Color(0xB03A1F53),
                    Color(0xB01F1028),
                    Color(0xE00A0B11),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
              child: Column(
                children: [
                  Row(
                    children: [
                      _roundBtn(Icons.close, onTap: () => Navigator.pop(context)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "What's the vibe?",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: List.generate(_vibeOptions.length, (i) {
                      final opt = _vibeOptions[i];
                      final selected = i == _activeVibe && !opt.isRandom;
                      return _buildVibeChip(
                        label: opt.label,
                        emoji: opt.emoji,
                        selected: selected,
                        isRandom: opt.isRandom,
                        onTap: () {
                          if (opt.isRandom) {
                            _randomize();
                            return;
                          }
                          setState(() {
                            _activeVibe = i;
                            _pickCardForActiveTheme();
                            _loadThemePhotos(_activeThemeKey);
                          });
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  _buildHeroCard(active),
                  const SizedBox(height: 16),
                  const Text(
                    'Choose a Smart Template ✨',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 220,
                    child: PageView.builder(
                      controller: _templateController,
                      itemCount: templateCards.length,
                      onPageChanged: (i) => setState(() => _templatePage = i),
                      itemBuilder: (_, i) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: _buildTemplateCard(templateCards[i]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(templateCards.length, (i) {
                      return Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: i == _templatePage
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.35),
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  _glowPillButton(
                    label: 'Generate Template',
                    icon: Icons.check_box_outlined,
                    onTap: _showChecklistSheet,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVibeChip({
    required String label,
    required String emoji,
    required bool selected,
    required bool isRandom,
    required VoidCallback onTap,
  }) {
    final bg = isRandom
        ? const LinearGradient(
            colors: [Color(0xFF6C2A4D), Color(0xFFB35B3A)],
          )
        : const LinearGradient(
            colors: [Color(0x1AFFFFFF), Color(0x0FFFFFFF)],
          );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? const Color(0xFFFFC26B)
                : Colors.white.withValues(alpha: 0.2),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFFFFC26B).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroCard(_InspoCard active) {
    return Container(
      width: double.infinity,
      height: 320,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFC26B).withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFC26B).withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image(
                image: _imageForCard(active),
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  Text(
                    active.title.toLowerCase().contains('party')
                        ? 'Wild Party Night'
                        : active.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    active.subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _glowPillButton(
                      label: 'Customize',
                      icon: Icons.edit,
                      onTap: () => _openCreateFromTemplate(active),
                      compact: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemplateCard(_InspoCard card) {
    return Container(
      width: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image(
                image: _imageForCard(card),
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.7),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  Text(
                    card.title.split(' ').take(3).join(' '),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    card.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _glowPillButton(
                    label: 'Use This Plan',
                    icon: Icons.arrow_forward,
                    onTap: () => _openCreateFromTemplate(card),
                    compact: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glowPillButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool compact = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 22,
          vertical: compact ? 8 : 12,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: const LinearGradient(
            colors: [Color(0xFFB65B2E), Color(0xFF7A3D2B)],
          ),
          border: Border.all(color: const Color(0xFFFFC26B).withValues(alpha: 0.7)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFC26B).withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: compact ? 12 : 15,
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, color: Colors.white, size: compact ? 14 : 18),
          ],
        ),
      ),
    );
  }

  void _openCreateFromTemplate(_InspoCard card) {
    final themeId = _themeIdFor(card.theme);
    final provider = _imageForCard(card);
    String? coverUrl;
    String? coverAsset;
    if (provider is NetworkImage) {
      coverUrl = provider.url;
    } else if (provider is AssetImage) {
      coverAsset = provider.assetName;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateEventScreen(
          userId: widget.userId,
          userName: widget.userName,
          template: EventTemplate(
            title: card.title,
            description: card.subtitle,
            coverUrl: coverUrl,
            coverAssetPath: coverAsset ?? card.imageAsset,
            themeId: themeId,
          ),
        ),
      ),
    );
  }

  String _themeIdFor(String themeKey) {
    switch (themeKey) {
      case 'birthday':
        return 'sunset';
      case 'trending':
        return 'neon';
      case 'chaos':
        return 'neon';
      case 'chill':
        return 'forest';
      case 'besties':
        return 'midnight';
      default:
        return 'home';
    }
  }

  Future<void> _showChecklistSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Checklist Generated',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              _checkItem('Pick a date and time'),
              _checkItem('Invite your guests'),
              _checkItem('Set the vibe & playlist'),
              _checkItem('Plan food and drinks'),
              _checkItem('Confirm location'),
              const SizedBox(height: 12),
              _glowPillButton(
                label: 'Create Event',
                icon: Icons.arrow_forward,
                onTap: () {
                  Navigator.pop(context);
                  _openCreateFromTemplate(_cards[_resolvedActiveCardIndex]);
                },
                compact: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _checkItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFFFFC26B), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(IconData icon, {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(26),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
          color: Colors.black.withValues(alpha: 0.2),
        ),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }
}

class _InspoCard {
  final String title;
  final String subtitle;
  final String vibeTag;
  final String emoji;
  final List<Color> colors;
  final String imageAsset;
  final String theme;

  const _InspoCard({
    required this.title,
    required this.subtitle,
    required this.vibeTag,
    required this.emoji,
    required this.colors,
    required this.imageAsset,
    required this.theme,
  });
}

class _VibeOption {
  final String label;
  final String emoji;
  final String? themeKey;
  final bool isRandom;

  const _VibeOption({
    required this.label,
    required this.emoji,
    this.themeKey,
    this.isRandom = false,
  });
}
