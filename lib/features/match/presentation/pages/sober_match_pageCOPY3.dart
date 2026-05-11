import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/utils/ui_scale.dart';

class SoberMatchPage extends StatefulWidget {
  const SoberMatchPage({super.key});

  @override
  State<SoberMatchPage> createState() => _SoberMatchPageState();
}

class _SoberMatchPageState extends State<SoberMatchPage>
    with SingleTickerProviderStateMixin {
  // Mock profiles
  final List<_Profile> _profiles = [
    _Profile(
      name: 'Natalia Nora',
      age: 24,
      location: 'Las Vegas, USA',
      bio:
          '“I’m a princess 💖… not because I have a Prince, '
          'but because my dad is a king 👑”',
      photo:
          'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?q=80&w=1200&auto=format&fit=crop',
    ),
    _Profile(
      name: 'Jasmine P.',
      age: 26,
      location: 'Sydney, AU',
      bio: 'Beach walks • Matcha • Night owl 🌙',
      photo:
          'https://images.unsplash.com/photo-1517841905240-472988babdf9?q=80&w=1200&auto=format&fit=crop',
    ),
    _Profile(
      name: 'Maya',
      age: 23,
      location: 'Cebu, PH',
      bio: 'Plant mom 🌿 | Cats > Dogs 🐱',
      photo:
          'https://images.unsplash.com/photo-1519345182560-3f2917c472ef?q=80&w=1200&auto=format&fit=crop',
    ),
    _Profile(
      name: 'Aiden',
      age: 28,
      location: 'Los Angeles, USA',
      bio: 'Design • Climbing • Sobriety day 487 ✨',
      photo:
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?q=80&w=1200&auto=format&fit=crop',
    ),
  ];

  // Drag state
  double _dx = 0;
  double _dy = 0;
  double _angle = 0; // radians
  bool _isAnimatingOut = false;

  static const _cardWidthInset = 16.0;
  static const _cardHeightInset = 120.0; // +10 so label has space

  void _onPanUpdate(DragUpdateDetails d) {
    if (_isAnimatingOut) return;
    setState(() {
      _dx += d.delta.dx;
      _dy += d.delta.dy;
      _angle = _dx * 0.0008;
    });
  }

  void _onPanEnd(DragEndDetails d) {
    if (_isAnimatingOut) return;
    final velocityX = d.velocity.pixelsPerSecond.dx;

    const threshold = 160.0;
    if (_dx > threshold || velocityX > 1200) {
      _animateOut(isLike: true);
    } else if (_dx < -threshold || velocityX < -1200) {
      _animateOut(isLike: false);
    } else {
      _resetPosition();
    }
  }

  void _resetPosition() {
    setState(() {
      _dx = 0;
      _dy = 0;
      _angle = 0;
    });
  }

  Future<void> _animateOut({required bool isLike}) async {
    setState(() => _isAnimatingOut = true);

    final sign = isLike ? 1 : -1;
    for (int i = 0; i < 12; i++) {
      await Future.delayed(const Duration(milliseconds: 8));
      setState(() {
        _dx += 40 * sign;
        _dy -= 6;
        _angle += 0.03 * sign;
      });
    }

    setState(() {
      if (_profiles.isNotEmpty) {
        final removed = _profiles.removeAt(0);
        // emit like/nope event here if needed
        _profiles.add(removed.copyForRecycle()); // loop the mock
      }
      _dx = 0;
      _dy = 0;
      _angle = 0;
      _isAnimatingOut = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // ✅ UI Scale integrated
    final insetW = UiScale.s(_cardWidthInset);
    final insetH = UiScale.s(_cardHeightInset);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Sober Match'),
        centerTitle: true,
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0.5,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // Subtle space gradient backdrop
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF0B0E1A),
                      const Color(0xFF0B0E1A),
                      const Color(0xFF0B0E1A).withOpacity(0.94),
                    ],
                  ),
                ),
              ),
            ),

            // "Find a Match" label above the cards
            Positioned(
              left: 0,
              right: 0,
              top: UiScale.s(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Find a Match',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: UiScale.s(18),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: UiScale.s(8)),
                  Container(
                    width: UiScale.s(160),
                    height: UiScale.s(1),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),

            // Card stack
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth;
                  final h = c.maxHeight;

                  final cardW = w - insetW * 2;
                  final cardH = h - insetH * 2;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Back cards (static, slightly scaled)
                      for (int i = min(3, _profiles.length - 1); i >= 1; i--)
                        _BackCard(
                          profile: _profiles[i],
                          width: cardW,
                          height: cardH,
                          indexFromTop: i,
                        ),

                      // Top interactive card
                      if (_profiles.isNotEmpty)
                        _buildTopCard(_profiles.first, cardW, cardH, scheme),
                    ],
                  );
                },
              ),
            ),

            // Bottom action bar
            Positioned(
              left: 0,
              right: 0,
              bottom: UiScale.s(22),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _RoundAction(
                    tooltip: 'Nope',
                    bg: Colors.white10,
                    border: Colors.redAccent.withOpacity(.35),
                    icon: Icons.close_rounded,
                    iconColor: Colors.redAccent,
                    onTap: () => _animateOut(isLike: false),
                  ),
                  _RoundAction(
                    big: true,
                    tooltip: 'Like',
                    bg: Colors.white10,
                    border: Colors.pinkAccent.withOpacity(.35),
                    icon: Icons.favorite_rounded,
                    iconColor: Colors.pinkAccent,
                    onTap: () => _animateOut(isLike: true),
                  ),
                  _RoundAction(
                    tooltip: 'Info',
                    bg: Colors.white10,
                    border: Colors.blueAccent.withOpacity(.35),
                    icon: Icons.info_rounded,
                    iconColor: Colors.blueAccent,
                    onTap: () {}, // open profile sheet etc.
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopCard(
    _Profile p,
    double width,
    double height,
    ColorScheme scheme,
  ) {
    final likeOpacity = (_dx / 120).clamp(0.0, 1.0);
    final nopeOpacity = (-_dx / 120).clamp(0.0, 1.0);

    return Positioned(
      left: (MediaQuery.of(context).size.width - width) / 2 + _dx,
      top: UiScale.s(_cardHeightInset) + _dy,
      child: Transform.rotate(
        angle: _angle,
        child: GestureDetector(
          onPanUpdate: _onPanUpdate,
          onPanEnd: _onPanEnd,
          child: _ProfileCard(
            profile: p,
            width: width,
            height: height,
            overlay: Stack(
              children: [
                // LIKE badge (right)
                Positioned(
                  top: UiScale.s(20),
                  right: UiScale.s(20),
                  child: Opacity(
                    opacity: likeOpacity,
                    child: const _Badge(
                      text: 'LIKE',
                      color: Colors.greenAccent,
                    ),
                  ),
                ),
                // NOPE badge (left)
                Positioned(
                  top: UiScale.s(20),
                  left: UiScale.s(20),
                  child: Opacity(
                    opacity: nopeOpacity,
                    child: const _Badge(text: 'NOPE', color: Colors.redAccent),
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

class _BackCard extends StatelessWidget {
  const _BackCard({
    required this.profile,
    required this.width,
    required this.height,
    required this.indexFromTop,
  });

  final _Profile profile;
  final double width;
  final double height;
  final int indexFromTop; // 1..3

  @override
  Widget build(BuildContext context) {
    final scale = 1 - indexFromTop * 0.04;
    final dy = indexFromTop * UiScale.s(12.0);

    return Positioned(
      left: (MediaQuery.of(context).size.width - width) / 2,
      top: UiScale.s(_SoberMatchPageState._cardHeightInset) + dy,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.topCenter,
        child: _ProfileCard(profile: profile, width: width, height: height),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.width,
    required this.height,
    this.overlay,
  });

  final _Profile profile;
  final double width;
  final double height;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final radius = UiScale.s(22.0);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0xAA000000),
            blurRadius: 24,
            spreadRadius: 2,
            offset: Offset(0, 16),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Photo
          Image.network(profile.photo, fit: BoxFit.cover),

          // Dark gradient for text legibility
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(.10),
                  Colors.black.withOpacity(.40),
                  Colors.black.withOpacity(.70),
                ],
              ),
            ),
          ),

          if (overlay != null) overlay!,

          // Bottom info slab
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                UiScale.s(16),
                UiScale.s(16),
                UiScale.s(16),
                UiScale.s(14),
              ),
              decoration: BoxDecoration(color: Colors.black.withOpacity(.20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${profile.name} ${profile.age}',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: UiScale.s(22),
                      height: 1.1,
                      letterSpacing: .2,
                    ),
                  ),
                  SizedBox(height: UiScale.s(4)),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: UiScale.s(16),
                        color: Colors.white70,
                      ),
                      SizedBox(width: UiScale.s(4)),
                      Flexible(
                        child: Text(
                          profile.location,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: UiScale.s(14),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: UiScale.s(8)),
                  Text(
                    profile.bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      height: 1.25,
                      fontSize: UiScale.s(14),
                    ),
                  ),
                  SizedBox(height: UiScale.s(4)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.onTap,
    required this.iconColor,
    required this.border,
    required this.bg,
    this.big = false,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;
  final Color border;
  final Color bg;
  final bool big;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final size = UiScale.s(big ? 72.0 : 60.0);
    final iconSize = UiScale.s(big ? 32.0 : 26.0);

    Widget btn = InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bg,
          border: Border.all(color: border, width: UiScale.s(1.2)),
          boxShadow: [
            BoxShadow(
              color: iconColor.withOpacity(.25),
              blurRadius: UiScale.s(16),
              spreadRadius: UiScale.s(1),
            ),
          ],
        ),
        child: Icon(icon, color: iconColor, size: iconSize),
      ),
    );

    if (tooltip != null) {
      btn = Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.25,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(12),
          vertical: UiScale.s(6),
        ),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: UiScale.s(2)),
          borderRadius: BorderRadius.circular(UiScale.s(10)),
          color: Colors.black.withOpacity(.2),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            fontSize: UiScale.s(14),
          ),
        ),
      ),
    );
  }
}

class _Profile {
  final String name;
  final int age;
  final String location;
  final String bio;
  final String photo;

  const _Profile({
    required this.name,
    required this.age,
    required this.location,
    required this.bio,
    required this.photo,
  });

  _Profile copyForRecycle() => _Profile(
    name: name,
    age: age,
    location: location,
    bio: bio,
    photo: photo,
  );
}
