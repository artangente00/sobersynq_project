import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../data/angel_number_state.dart';

class AngelNumberResultPage extends StatefulWidget {
  const AngelNumberResultPage({super.key, required this.number});

  final int number;

  @override
  State<AngelNumberResultPage> createState() => _AngelNumberResultPageState();
}

class _AngelNumberResultPageState extends State<AngelNumberResultPage> {
  late final Random _rand = Random(widget.number);
  late final bool _usePurple = widget.number.isEven;
  late final String _cosmicMessage = _pick(_cosmicMessages);
  late final String _recoveryInsight = _pick(_recoveryInsights);
  late final String _affirmation = _buildAffirmation();
  late final List<String> _themes = _pickWords(5);
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _isFavorite = AngelNumberState.isFavorite(widget.number);
  }

  @override
  Widget build(BuildContext context) {
    final gradient = _usePurple ? _purpleGradient : _amberGradient;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              UiScale.s(20),
              UiScale.s(12),
              UiScale.s(20),
              UiScale.s(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildNav(),
                SizedBox(height: UiScale.s(18)),
                _sectionLabel('Cosmic Message'),
                SizedBox(height: UiScale.s(10)),
                Text(
                  _cosmicMessage,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: UiScale.s(16),
                    height: 1.5,
                  ),
                ),
                SizedBox(height: UiScale.s(18)),
                _sectionLabel('In your Recovery'),
                SizedBox(height: UiScale.s(10)),
                _iconCard(_recoveryInsight),
                SizedBox(height: UiScale.s(18)),
                _sectionLabel('Your Affirmation'),
                SizedBox(height: UiScale.s(10)),
                _iconCard(_affirmation, icon: Icons.favorite_border),
                SizedBox(height: UiScale.s(16)),
                _sectionLabel('Themes'),
                SizedBox(height: UiScale.s(8)),
                _themeRow(),
                SizedBox(height: UiScale.s(22)),
                _copyButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNav() {
    final words = _pickWords(3).join(' / ').toUpperCase();
    final icon = _pick(_icons);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        Container(
          padding: EdgeInsets.all(UiScale.s(12)),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: _usePurple
                  ? [const Color(0xFF9F7AEA), const Color(0xFF7C3AED)]
                  : [const Color(0xFFFACC15), const Color(0xFFF59E0B)],
            ),
            boxShadow: [
              BoxShadow(
                color:
                    (_usePurple
                            ? const Color(0xFF7C3AED)
                            : const Color(0xFFF59E0B))
                        .withOpacity(0.45),
                blurRadius: UiScale.s(16),
                spreadRadius: UiScale.s(2),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: UiScale.s(22)),
        ),
        SizedBox(width: UiScale.s(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.number.toString(),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: UiScale.s(26),
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: UiScale.s(4)),
              Text(
                words,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.72),
                  fontSize: UiScale.s(11),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _toggleFavorite,
          icon: Icon(
            _isFavorite ? Icons.favorite : Icons.favorite_border,
            color: const Color(0xFFC9A84C),
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) {
    return Row(
      children: [
        Container(
          width: UiScale.s(2),
          height: UiScale.s(22),
          color: Colors.white.withOpacity(0.45),
        ),
        SizedBox(width: UiScale.s(8)),
        Text(
          text.toUpperCase(),
          style: TextStyle(
            color: Colors.white,
            fontSize: UiScale.s(10),
            letterSpacing: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _iconCard(String text, {IconData? icon}) {
    final resolvedIcon = icon ?? _pick(_icons);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(UiScale.s(18)),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      padding: EdgeInsets.all(UiScale.s(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(UiScale.s(10)),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.08),
            ),
            child: Icon(
              resolvedIcon,
              color: const Color(0xFFC9A84C),
              size: UiScale.s(20),
            ),
          ),
          SizedBox(width: UiScale.s(12)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white,
                fontSize: UiScale.s(14),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _themeRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _themes
            .map(
              (theme) => Container(
                margin: EdgeInsets.only(right: UiScale.s(8)),
                padding: EdgeInsets.symmetric(
                  horizontal: UiScale.s(12),
                  vertical: UiScale.s(8),
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withOpacity(0.18)),
                  color: Colors.white.withOpacity(0.07),
                ),
                child: Text(
                  theme,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: UiScale.s(11),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _copyButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _copyAffirmation,
        icon: const Icon(Icons.copy_rounded, color: Colors.black),
        label: Text(
          'Copy Affirmation',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
            fontSize: UiScale.s(12),
          ),
        ),
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.symmetric(
            horizontal: UiScale.s(14),
            vertical: UiScale.s(12),
          ),
          backgroundColor: const Color(0xFFC9A84C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UiScale.s(14)),
          ),
          elevation: 4,
        ),
      ),
    );
  }

  void _toggleFavorite() {
    final saved = AngelNumberState.toggleFavorite(widget.number);
    setState(() => _isFavorite = saved);
    _showSnack(saved ? 'Saved to Favorites' : 'Removed from Favorites');
  }

  Future<void> _copyAffirmation() async {
    await Clipboard.setData(ClipboardData(text: _affirmation));
    _showSnack('Affirmation copied');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  T _pick<T>(List<T> list) => list[_rand.nextInt(list.length)];

  List<String> _pickWords(int count) {
    final result = <String>[];
    final pool = [..._wordBank];
    for (var i = 0; i < count && pool.isNotEmpty; i++) {
      result.add(pool.removeAt(_rand.nextInt(pool.length)));
    }
    return result;
  }

  String _buildAffirmation() {
    final word = _pick(_wordBank);
    final verb = _pick(_verbs);
    return 'I ${verb.toLowerCase()} the guidance of ${widget.number} and move with $word every step of the way.';
  }

  static const List<String> _wordBank = [
    'clarity',
    'grace',
    'courage',
    'trust',
    'healing',
    'focus',
    'serenity',
    'purpose',
    'patience',
    'devotion',
    'service',
    'resilience',
  ];

  static const List<String> _verbs = [
    'welcome',
    'honor',
    'trust',
    'embrace',
    'amplify',
    'receive',
  ];

  static const List<String> _cosmicMessages = [
    'The universe is synchronizing small wins to keep you steady?notice the gentle nudges today.',
    'You are exactly on time. The sequence you saw is a compass, not a stopwatch.',
    'Your guides are asking for one bold, honest conversation. Lead with truth and softness.',
    'Stillness is the strategy. Let answers land before you move.',
  ];

  static const List<String> _recoveryInsights = [
    'Set a tiny boundary that protects your peace for the next 24 hours.',
    'Reach out to someone who has already walked this step?borrow their belief.',
    'Anchor your evening with a ritual: breath, water, and one honest journal line.',
    'Celebrate micro-milestones; they are proof you can trust yourself.',
  ];

  static const List<IconData> _icons = [
    Icons.auto_awesome,
    Icons.waves,
    Icons.spa,
    Icons.bolt,
    Icons.brightness_5,
    Icons.self_improvement,
  ];

  static const Gradient _purpleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.fromRGBO(124, 58, 237, 0.15),
      Color.fromRGBO(124, 58, 237, 0.04),
    ],
  );

  static const Gradient _amberGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.fromRGBO(245, 158, 11, 0.15),
      Color.fromRGBO(245, 158, 11, 0.04),
    ],
  );
}
