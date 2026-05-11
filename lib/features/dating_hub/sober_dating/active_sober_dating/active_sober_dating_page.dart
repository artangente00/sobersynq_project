import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../routes/app_routes.dart';
import '../services/sober_dating_service.dart';

class ActiveSoberDatingPage extends StatefulWidget {
  const ActiveSoberDatingPage({
    super.key,
    this.city,
    this.state,
    this.soberMatchCount,
  });

  final String? city;
  final String? state;
  final int? soberMatchCount;

  @override
  State<ActiveSoberDatingPage> createState() => _ActiveSoberDatingPageState();
}

class _ActiveSoberDatingPageState extends State<ActiveSoberDatingPage>
    with SingleTickerProviderStateMixin {
  static const Color _pink = Color(0xFFEC4899);
  static const Color _pinkSoft = Color(0xFFF9A8D4);
  static const Color _surface = Color(0xFF12162B);
  static const Color _surfaceBorder = Color(0xFF2A2F4A);
  static const String _profilesAsset =
      'lib/features/dating_hub/sober_dating/active_sober_dating/test_profiles.json';
  static const String _matchesAsset =
      'lib/features/dating_hub/sober_dating/active_sober_dating/test_matches.json';
  static const String _messagesAsset =
      'lib/features/dating_hub/sober_dating/active_sober_dating/test_messages.json';
  static const String _promptsAsset =
      'lib/features/dating_hub/sober_dating/active_sober_dating/prompts.json';

  static const List<String> _tabs = [
    'Profiles',
    'Matches',
    'Prompts',
    'Messages',
  ];

  static const Map<String, IconData> _categoryIcons = {
    'Emotional Intelligence': Icons.psychology_rounded,
    'Spiritual Connection': Icons.self_improvement_rounded,
    'Healing-Centered': Icons.healing_rounded,
    'First Contact': Icons.waving_hand_rounded,
    'Fun & Playful': Icons.celebration_rounded,
  };

  static const Map<String, String> _questionLabels = {
    'kids': 'Kids',
    'marriage_goals': 'Marriage Goals',
    'faith_spirituality': 'Faith / Spirituality',
    'relationship_type': 'Relationship Type',
    'emotional_availability': 'Emotional Availability',
    'relationship_intent': 'Relationship Intent',
    'sobriety_start_date': 'Sobriety Start Date',
    'recovery_support_group': 'Recovery Support Group',
  };

  late final TabController _tabController;
  final SoberDatingService _service = SoberDatingService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<_ProfileData> _profiles = const [];
  List<_MatchData> _mutualMatches = const [];
  List<_MatchData> _pendingLikes = const [];
  List<_ConversationData> _conversations = const [];
  List<_PromptData> _allPrompts = const [];
  List<_PromptData> _promptCategories = const [];
  bool _isLoading = true;
  bool _isPremium = false;
  String? _loadError;
  _ProfileData? _selectedProfile;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this)
      ..addListener(() {
        if (mounted) {
          setState(() {});
        }
      });
    _loadMockData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            _buildTabs(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildProfilesTab(),
                  _buildMatchesTab(),
                  _buildPromptsTab(),
                  _buildMessagesTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadMockData() async {
    try {
      // Load prompts from local asset as fallback
      final promptsJson = await rootBundle.loadString(_promptsAsset);
      final decodedPrompts = jsonDecode(promptsJson) as List<dynamic>;

      if (!mounted) return;

      setState(() {
        _allPrompts = decodedPrompts
            .map((item) => _PromptData.fromJson(item as Map<String, dynamic>))
            .toList();
      });

      await _loadFirebaseData();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Unable to load sober dating data.';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadFirebaseData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      // Check premium status from users table
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userTier = userDoc.data()?['tier']?.toString() ?? 'free';
      _isPremium = userTier != 'free' && userTier.isNotEmpty;

      // Load profiles, matches, pending, and user prompts in parallel
      final results = await Future.wait([
        _service.getLocalProfiles(),
        _service.getMutualMatches(),
        _service.getPendingLikes(),
        _service.ensureTodayPrompt(isPremium: _isPremium),
        _service.getCurrentUserData(),
      ]);

      final rawProfiles = results[0] as List<Map<String, dynamic>>;
      final rawMatches = results[1] as List<Map<String, dynamic>>;
      final rawPending = results[2] as List<Map<String, dynamic>>;
      final rawPrompts = results[3] as List<Map<String, dynamic>>;
      final myData = results[4] as Map<String, dynamic>?;

      // Build profile list
      final profiles = rawProfiles.map((p) {
        final answers = _parseWaitlistAnswers(p['answers'] as List<dynamic>? ?? []);
        final dob = answers['date_of_birth'] ?? '';
        final age = _calculateAge(dob);
        final matchingKeys = (p['matchingKeys'] as List<dynamic>? ?? [])
            .map((k) => k.toString())
            .toList();
        final whyReasons = matchingKeys
            .where((k) => _questionLabels.containsKey(k))
            .map((k) => 'You both align on ${_questionLabels[k]}')
            .toList();
        if (answers['state']?.isNotEmpty == true) {
          whyReasons.insert(0, 'You\'re both in ${answers['city'] ?? p['city']}, ${answers['state'] ?? p['state']}');
        }
        return _ProfileData(
          uid: p['userId'] as String,
          firstName: (p['fullName'] as String).split(' ').first,
          lastName: (p['fullName'] as String).split(' ').skip(1).join(' '),
          image: p['profilePhotoUrl'] as String? ?? '',
          description: p['tagLine'] as String? ?? 'Recovery-minded member in your area.',
          matchCompatibility: p['compatibility'] as int? ?? 0,
          matchDescription: _compatibilityLabel(p['compatibility'] as int? ?? 0),
          age: age,
          answers: answers,
          whyYouMatch: whyReasons,
        );
      }).toList();

      // Build mutual matches
      final mutual = rawMatches.map((m) {
        final answers = _parseWaitlistAnswers(m['answers'] as List<dynamic>? ?? []);
        final dob = answers['date_of_birth'] ?? '';
        return _MatchData(
          uid: m['userId'] as String,
          fullName: m['fullName'] as String? ?? '',
          image: m['profilePhotoUrl'] as String? ?? '',
          age: _calculateAge(dob),
          likedDate: DateTime.now().toIso8601String(),
          answers: answers,
          description: m['tagLine'] as String? ?? '',
        );
      }).toList();

      // Build pending likes
      final pending = rawPending.map((p) => _MatchData(
        uid: p['userId'] as String,
        fullName: p['fullName'] as String? ?? '',
        image: p['profilePhotoUrl'] as String? ?? '',
        age: 0,
        likedDate: '',
      )).toList();

      // Build prompts from Firebase or fallback to local
      List<_PromptData> promptFeed;
      if (rawPrompts.isNotEmpty) {
        promptFeed = rawPrompts.map((p) => _PromptData(
          id: p['id']?.toString() ?? '',
          category: p['category']?.toString() ?? '',
          question: p['question']?.toString() ?? '',
          answer: p['answer']?.toString() ?? '',
        )).toList();
      } else {
        // Fallback: use local prompts with saved answers
        final savedAnswers = _parseSavedPromptAnswers(myData?['saved_prompt_answers']);
        final startedAt = _resolvePromptFeedStartedAt(myData ?? {});
        final count = _visiblePromptCount(startedAt, _allPrompts.length);
        promptFeed = _allPrompts.take(count).map((p) =>
          p.copyWith(answer: savedAnswers[p.id] ?? '')).toList();
      }

      if (!mounted) return;

      setState(() {
        _profiles = profiles;
        _mutualMatches = mutual;
        _pendingLikes = pending;
        _promptCategories = promptFeed;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        // Show whatever data we have
      });
    }
  }

  int _calculateAge(String dob) {
    if (dob.isEmpty) return 0;
    final parsed = DateTime.tryParse(dob);
    if (parsed == null) return 0;
    final now = DateTime.now();
    int age = now.year - parsed.year;
    if (now.month < parsed.month ||
        (now.month == parsed.month && now.day < parsed.day)) age--;
    return age;
  }

  String _compatibilityLabel(int pct) {
    if (pct >= 80) return 'Exceptional Match';
    if (pct >= 60) return 'Strong Match';
    if (pct >= 40) return 'Good Match';
    return 'Potential Match';
  }

  String _formatDateOfBirth(String dob) {
    if (dob.isEmpty) return '';
    final parsed = DateTime.tryParse(dob);
    if (parsed == null) return dob;
    return DateFormat('MMM dd, yyyy').format(parsed);
  }

  void _showFullProfileModal(_ProfileData profile) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFF0D1025),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Profile image
                  Center(
                    child: _AvatarThumb(
                      label: profile.fullName,
                      image: profile.image,
                      size: 120,
                      borderRadius: 28,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Name + age
                  Center(
                    child: Text(
                      '${profile.fullName}, ${profile.age}',
                      style: AppTheme.headingMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Tagline
                  Center(
                    child: Text(
                      profile.description,
                      textAlign: TextAlign.center,
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Birth date
                  if ((profile.answers['date_of_birth'] ?? '').isNotEmpty)
                    Center(
                      child: Text(
                        'Born ${_formatDateOfBirth(profile.answers['date_of_birth']!)}',
                        style: AppTheme.caption.copyWith(
                          color: _pinkSoft,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  // Compatibility pill
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: _pink.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${profile.matchCompatibility}% ${profile.matchDescription}',
                        style: AppTheme.caption.copyWith(
                          color: _pinkSoft,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // All answers
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: _surfaceBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Full Profile',
                          style: AppTheme.bodyLarge.copyWith(
                            color: _pink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...profile.answers.entries.map((entry) {
                          final label = _questionLabels[entry.key] ?? _prettifyKey(entry.key);
                          String value = entry.value;
                          if (entry.key == 'date_of_birth') {
                            value = _formatDateOfBirth(entry.value);
                          }
                          return Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.1),
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    label,
                                    style: AppTheme.bodyMedium.copyWith(
                                      color: Colors.white.withValues(alpha: 0.5),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    value,
                                    style: AppTheme.bodyMedium.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  // Why You Match in modal
                  if (profile.whyYouMatch.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: _surfaceBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Why You Match',
                            style: AppTheme.bodyLarge.copyWith(
                              color: _pink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...profile.whyYouMatch.map(
                            (reason) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.check_circle_rounded, color: _pinkSoft, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      reason,
                                      style: AppTheme.bodyMedium.copyWith(
                                        color: Colors.white.withValues(alpha: 0.84),
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _prettifyKey(String key) {
    return key.replaceAll('_', ' ').split(' ').map((w) =>
        w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
  }

  void _showMatchDetailModal(_MatchData match) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFF0D1025),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Profile image
                  Center(
                    child: _AvatarThumb(
                      label: match.fullName,
                      image: match.image,
                      size: 120,
                      borderRadius: 28,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Name + age
                  Center(
                    child: Text(
                      '${match.fullName}, ${match.age}',
                      style: AppTheme.headingMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (match.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Center(
                      child: Text(
                        match.description,
                        textAlign: TextAlign.center,
                        style: AppTheme.bodyMedium.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                  // Birth date
                  if ((match.answers['date_of_birth'] ?? '').isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'Born ${_formatDateOfBirth(match.answers['date_of_birth']!)}',
                        style: AppTheme.caption.copyWith(
                          color: _pinkSoft,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  // Answers
                  if (match.answers.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: _surfaceBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'About ${match.fullName.split(' ').first}',
                            style: AppTheme.bodyLarge.copyWith(
                              color: _pink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...match.answers.entries
                              .where((e) => _questionLabels.containsKey(e.key))
                              .map((entry) {
                            final label = _questionLabels[entry.key]!;
                            String value = entry.value;
                            if (entry.key == 'date_of_birth') {
                              value = _formatDateOfBirth(entry.value);
                            }
                            return Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.1),
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: AppTheme.bodyMedium.copyWith(
                                        color: Colors.white.withValues(alpha: 0.5),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      value,
                                      style: AppTheme.bodyMedium.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  const SizedBox(height: 24),
                  // Message User button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop(); // close modal
                        _navigateToChat(match);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _pink,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      icon: const Icon(Icons.chat_bubble_rounded, size: 20),
                      label: const Text(
                        'Message User',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _navigateToChat(_MatchData match) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final threadId = _service.buildThreadId(uid, match.uid);
    final convo = _ConversationData(
      uid: match.uid,
      fullName: match.fullName,
      image: match.image,
      messages: const [],
    );

    // Switch to Messages tab then push the detail page
    _tabController.animateTo(3);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _MessageDetailPage(
          conversation: convo,
          threadId: threadId,
          service: _service,
          userPrompts: _promptCategories,
          isPremium: _isPremium,
        ),
      ),
    );
  }

  // ── Header (badge removed) ──────────────────────────────────────────

  Widget _buildHeader() {
    final location = [
      if ((widget.city ?? '').isNotEmpty) widget.city,
      if ((widget.state ?? '').isNotEmpty) widget.state,
    ].join(', ');

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF831843), Color(0xFFDB2777), Color(0xFFF472B6)],
          stops: [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: _pink.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -30,
            right: -12,
            child: Container(
              height: 120,
              width: 120,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -40,
            left: -8,
            child: Container(
              height: 110,
              width: 110,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  height: 58,
                  width: 58,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.26),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'SOBERSYNQ',
                  textAlign: TextAlign.center,
                  style: AppTheme.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sober Dating',
                  textAlign: TextAlign.center,
                  style: AppTheme.headingMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Text(
                    location.isEmpty
                        ? 'Profiles, prompts, and conversations are now live.'
                        : '$location is live with recovery-aware dating tools.',
                    textAlign: TextAlign.center,
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      height: 1.35,
                    ),
                  ),
                ),
                if (widget.soberMatchCount != null) ...[
                  const SizedBox(height: 14),
                  _buildHeaderPill(
                    icon: Icons.groups_rounded,
                    label: '${widget.soberMatchCount} members ready',
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderPill({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            label,
            style: AppTheme.caption.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ── Tabs (horizontally scrollable) ──────────────────────────────────

  Widget _buildTabs() {
    return Container(
      color: AppTheme.backgroundColor,
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final isActive = _tabController.index == index;
          return Expanded(
            child: InkWell(
              onTap: () => _tabController.animateTo(index),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isActive ? _pink : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  _tabs[index],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodyMedium.copyWith(
                    color: isActive
                        ? _pink
                        : Colors.white.withValues(alpha: 0.55),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ── Profiles tab ────────────────────────────────────────────────────

  Widget _buildProfilesTab() {
    if (_isLoading) {
      return _buildLoadingTab('Loading profiles...');
    }
    if (_loadError != null) {
      return _buildErrorTab(_loadError!);
    }

    if (_selectedProfile != null) {
      return _buildProfileDetail(_selectedProfile!);
    }

    return RefreshIndicator(
      color: _pink,
      onRefresh: _loadFirebaseData,
      child: ListView.separated(
        key: const PageStorageKey<String>('active-sober-dating-profiles'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: _profiles.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () => setState(() => _selectedProfile = _profiles[index]),
            child: _SoberDatingProfileCard(profile: _profiles[index]),
          );
        },
      ),
    );
  }

  Widget _buildProfileDetail(_ProfileData profile) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // 2.1 Back button row
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            onPressed: () => setState(() => _selectedProfile = null),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ),
        const SizedBox(height: 12),

        // 2.2 Gradient card — compatibility, description
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment(-1, -1),
              end: Alignment(1, 1),
              colors: [Color(0x33F472B6), Color(0x336366F1)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _surfaceBorder),
          ),
          child: Column(
            children: [
              Text(
                '${profile.matchCompatibility}%',
                style: AppTheme.headingMedium.copyWith(
                  color: _pink,
                  fontWeight: FontWeight.w800,
                  fontSize: 32,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                profile.matchDescription,
                style: AppTheme.bodyLarge.copyWith(
                  color: _pinkSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                profile.description,
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 2.3 Action icons — close (red), heart (pink)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildActionIcon(
              icon: Icons.close_rounded,
              color: Colors.redAccent,
              size: 44,
              iconSize: 24,
              onTap: () => _onDismissProfile(profile),
            ),
            const SizedBox(width: 20),
            _buildActionIcon(
              icon: Icons.favorite_rounded,
              color: _pink,
              size: 44,
              iconSize: 24,
              onTap: () => _onLikeProfile(profile),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // 2.4 About section (key fields only)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _surfaceBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'About ${profile.firstName}',
                style: AppTheme.bodyLarge.copyWith(
                  color: _pink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              ...profile.answers.entries
                  .where((e) => _questionLabels.containsKey(e.key))
                  .map((entry) {
                final label = _questionLabels[entry.key]!;
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        // Why You Match section — always show
        if (profile.whyYouMatch.isNotEmpty) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _surfaceBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Why You Match',
                  style: AppTheme.bodyLarge.copyWith(
                    color: _pink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                ...profile.whyYouMatch.map(
                  (reason) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '- ',
                          style: AppTheme.bodyMedium.copyWith(
                            color: _pinkSoft,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            reason,
                            style: AppTheme.bodyMedium.copyWith(
                              color: Colors.white.withValues(alpha: 0.84),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),

        // 2.5 View Full Profile button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => _showFullProfileModal(profile),
            style: ElevatedButton.styleFrom(
              backgroundColor: _pink,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const Text(
              'View Full Profile',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionIcon({
    required IconData icon,
    required Color color,
    required double size,
    required double iconSize,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: size,
        width: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: color, size: iconSize),
      ),
    );
  }

  Future<void> _onDismissProfile(_ProfileData profile) async {
    if (profile.uid.isEmpty) return;
    await _service.dismissUser(profile.uid);
    if (!mounted) return;
    setState(() {
      _profiles = _profiles.where((p) => p.uid != profile.uid).toList();
      _selectedProfile = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile dismissed')),
    );
  }

  Future<void> _onLikeProfile(_ProfileData profile) async {
    if (profile.uid.isEmpty) return;
    await _service.likeUser(profile.uid);
    if (!mounted) return;
    setState(() {
      _profiles = _profiles.where((p) => p.uid != profile.uid).toList();
      _selectedProfile = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile liked! They\'ll see you in their Pending tab.')),
    );
  }

  // ── Matches tab ─────────────────────────────────────────────────────

  Widget _buildMatchesTab() {
    if (_isLoading) {
      return _buildLoadingTab('Loading matches...');
    }
    if (_loadError != null) {
      return _buildErrorTab(_loadError!);
    }

    return RefreshIndicator(
      color: _pink,
      onRefresh: _loadFirebaseData,
      child: ListView(
        key: const PageStorageKey<String>('active-sober-dating-matches'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        children: [
          // 1. Title: "Your Matches (n)"
          Text(
            'Your Matches (${_mutualMatches.length})',
          style: AppTheme.headingMedium.copyWith(
            color: _pink,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        // 2. Label
        Text(
          'People who liked you back',
          style: AppTheme.bodyMedium.copyWith(
            color: Colors.white.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 16),
        // 3. Grid of match cards — 2 per row
        if (_mutualMatches.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No mutual matches yet. Keep exploring profiles!',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _mutualMatches.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              mainAxisExtent: 260,
            ),
            itemBuilder: (context, index) {
              final match = _mutualMatches[index];
              return GestureDetector(
                onTap: () => _showMatchDetailModal(match),
                child: _SoberDatingMatchCard(match: match),
              );
            },
          ),
        const SizedBox(height: 24),
        // 4. Title: "Pending (n)"
        Text(
          'Pending (${_pendingLikes.length})',
          style: AppTheme.headingMedium.copyWith(
            color: _pink,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        // 5. Label
        Text(
          'People who liked you - like them back to match',
          style: AppTheme.bodyMedium.copyWith(
            color: Colors.white.withValues(alpha: 0.6),
          ),
        ),
        if (!_isPremium) ...[
        const SizedBox(height: 20),
        // 6. Upgrade subscription button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pushNamed(AppRoutes.paywall);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _pink,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: const Icon(Icons.workspace_premium_rounded),
            label: const Text(
              'Upgrade subscription to view all',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        ),
        ],
      ],
      ),
    );
  }

  // ── Prompts tab ─────────────────────────────────────────────────────

  Widget _buildPromptsTab() {
    if (_isLoading) {
      return _buildLoadingTab('Loading prompts...');
    }
    if (_loadError != null) {
      return _buildErrorTab(_loadError!);
    }

    return RefreshIndicator(
      color: _pink,
      onRefresh: _loadFirebaseData,
      child: ListView(
        key: const PageStorageKey<String>('active-sober-dating-prompts'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        children: [
          Row(
            children: [
              Icon(Icons.favorite_rounded, color: _pinkSoft, size: 22),
            const SizedBox(width: 10),
            Text(
              'Daily Synq Prompt Feed',
              style: AppTheme.headingMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 21.6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'One prompt unlocks today, and one more unlocks every day after that.',
          style: AppTheme.bodyMedium.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12.6,
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(_promptCategories.length, (index) {
          final p = _promptCategories[index];
          final icon =
              _categoryIcons[p.category] ?? Icons.lightbulb_outline_rounded;
          return Padding(
            padding: EdgeInsets.only(
              bottom: index < _promptCategories.length - 1 ? 12 : 0,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _showPromptComposer(p),
                borderRadius: BorderRadius.circular(22),
                child: Ink(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _surfaceBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(icon, color: _pinkSoft, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            p.category,
                            style: AppTheme.caption.copyWith(
                              color: _pinkSoft,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              fontSize: 10.8,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        p.question,
                        style: AppTheme.bodyLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (p.answer.isNotEmpty) ...[
                        Text(
                          'Your answer',
                          style: AppTheme.caption.copyWith(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          p.answer,
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.88),
                            height: 1.35,
                          ),
                        ),
                      ] else
                        Text(
                          'Tap to answer privately or send to your matches.',
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.52),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'Get 1 Free Prompt Per Day',
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.6),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (!_isPremium) ...[
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.paywall),
            style: ElevatedButton.styleFrom(
              backgroundColor: _pink,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: const Icon(Icons.workspace_premium_rounded),
            label: const Text(
              'Upgrade to 3 Prompts Per Day',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        ),
        ],
      ],
      ),
    );
  }

  Future<void> _showPromptComposer(_PromptData prompt) async {
    final controller = TextEditingController(text: prompt.answer);
    bool isSaving = false;
    bool isSending = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final busy = isSaving || isSending;
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                20,
                16,
                MediaQuery.of(sheetContext).viewInsets.bottom + 16,
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      prompt.category,
                      style: AppTheme.caption.copyWith(
                        color: _pinkSoft,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      prompt.question,
                      style: AppTheme.headingMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: _surfaceBorder.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _surfaceBorder),
                      ),
                      child: TextField(
                        controller: controller,
                        maxLines: 5,
                        minLines: 3,
                        enabled: !busy,
                        style: AppTheme.bodyMedium.copyWith(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Write your answer...',
                          hintStyle: AppTheme.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: busy
                                ? null
                                : () async {
                                    final answer = controller.text.trim();
                                    if (answer.isEmpty) {
                                      ScaffoldMessenger.of(this.context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Write an answer before saving.'),
                                        ),
                                      );
                                      return;
                                    }

                                    setModalState(() => isSaving = true);
                                    await _savePromptAnswer(
                                      prompt: prompt,
                                      answer: answer,
                                      sendToMatches: false,
                                    );
                                    if (mounted) {
                                      Navigator.of(sheetContext).pop();
                                    }
                                  },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(color: _pink.withValues(alpha: 0.5)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: isSaving
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Text(
                                    'Save Privately',
                                    style: TextStyle(fontWeight: FontWeight.w700),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: busy
                                ? null
                                : () async {
                                    final answer = controller.text.trim();
                                    if (answer.isEmpty) {
                                      ScaffoldMessenger.of(this.context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Write an answer before sending.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }

                                    setModalState(() => isSending = true);
                                    await _savePromptAnswer(
                                      prompt: prompt,
                                      answer: answer,
                                      sendToMatches: true,
                                    );
                                    if (mounted) {
                                      Navigator.of(sheetContext).pop();
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _pink,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: isSending
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Text(
                                    'Send to Match',
                                    style: TextStyle(fontWeight: FontWeight.w700),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    controller.dispose();
  }

  Future<void> _savePromptAnswer({
    required _PromptData prompt,
    required String answer,
    required bool sendToMatches,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    // Save answer to the prompt
    await _service.savePromptAnswer(prompt.id, answer);

    // Also save to the legacy saved_prompt_answers map
    await _firestore.collection('dating_waitlist_sober_dating').doc(uid).set({
      'saved_prompt_answers': {
        prompt.id: {
          'category': prompt.category,
          'question': prompt.question,
          'answer': answer,
          'updatedAt': FieldValue.serverTimestamp(),
          if (sendToMatches) 'sharedAt': FieldValue.serverTimestamp(),
        },
      },
    }, SetOptions(merge: true));

    if (!mounted) {
      return;
    }

    setState(() {
      _allPrompts = _allPrompts
          .map(
            (item) =>
                item.id == prompt.id ? item.copyWith(answer: answer) : item,
          )
          .toList();
      _promptCategories = _promptCategories
          .map(
            (item) =>
                item.id == prompt.id ? item.copyWith(answer: answer) : item,
          )
          .toList();
    });

    if (sendToMatches) {
      await _sendPromptToMatchingUsers(prompt: prompt, answer: answer);
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Answer saved privately')));
    }
  }

  Future<void> _sendPromptToMatchingUsers({
    required _PromptData prompt,
    required String answer,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (_mutualMatches.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No mutual matches to send to yet.')),
        );
      }
      return;
    }

    final messageText = 'Prompt: ${prompt.question}\n\nMy answer: $answer';

    for (final match in _mutualMatches) {
      if (match.uid.isNotEmpty) {
        await _service.sendMessage(toUid: match.uid, text: messageText);
      }
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Prompt sent to ${_mutualMatches.length} matched users',
        ),
      ),
    );
  }

  DateTime _resolvePromptFeedStartedAt(Map<String, dynamic> waitlistData) {
    final rawValue = waitlistData['prompt_feed_started_at'];
    if (rawValue is Timestamp) {
      return rawValue.toDate();
    }
    if (rawValue is String) {
      final parsed = DateTime.tryParse(rawValue);
      if (parsed != null) {
        return parsed;
      }
    }

    return DateTime.now();
  }

  int _visiblePromptCount(DateTime startedAt, int totalPromptCount) {
    if (totalPromptCount <= 0) {
      return 0;
    }

    final now = DateTime.now();
    final startedDate = DateTime(
      startedAt.year,
      startedAt.month,
      startedAt.day,
    );
    final today = DateTime(now.year, now.month, now.day);
    final unlocked = today.difference(startedDate).inDays + 1;
    return unlocked.clamp(1, totalPromptCount) as int;
  }

  Map<String, String> _parseSavedPromptAnswers(dynamic rawValue) {
    final answers = <String, String>{};
    if (rawValue is! Map) {
      return answers;
    }

    rawValue.forEach((key, value) {
      if (value is Map) {
        final answer = value['answer']?.toString().trim() ?? '';
        if (answer.isNotEmpty) {
          answers[key.toString()] = answer;
        }
      } else {
        final answer = value?.toString().trim() ?? '';
        if (answer.isNotEmpty) {
          answers[key.toString()] = answer;
        }
      }
    });

    return answers;
  }

  Map<String, String> _parseWaitlistAnswers(List<dynamic> rawAnswers) {
    final answers = <String, String>{};
    for (final rawAnswer in rawAnswers) {
      if (rawAnswer is! Map) continue;
      final answer = Map<String, dynamic>.from(
        rawAnswer.map((key, value) => MapEntry(key.toString(), value)),
      );
      final questionId = answer['questionId']?.toString() ?? '';
      if (questionId.isEmpty) continue;
      final values =
          (answer['questionAnswers'] as List<dynamic>? ?? const <dynamic>[])
              .map((item) => item.toString())
              .where((item) => item.isNotEmpty)
              .toList();
      if (values.isNotEmpty) answers[questionId] = values.join(', ');
    }
    return answers;
  }

  // ── Messages tab ────────────────────────────────────────────────────

  Widget _buildMessagesTab() {
    if (_isLoading) {
      return _buildLoadingTab('Loading messages...');
    }
    if (_loadError != null) {
      return _buildErrorTab(_loadError!);
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _service.streamThreads(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingTab('Loading conversations...');
        }
        final threads = snapshot.data ?? [];
        if (threads.isEmpty) {
          return Center(
            child: Text(
              'No conversations yet. Like a profile to start!',
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          );
        }

        return RefreshIndicator(
          color: _pink,
          onRefresh: _loadFirebaseData,
          child: ListView.separated(
            key: const PageStorageKey<String>('active-sober-dating-messages'),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            itemCount: threads.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final thread = threads[index];
              final otherUid = thread['otherUid'] as String? ?? '';
              final lastText = thread['lastText'] as String? ?? '';
              final threadId = thread['threadId'] as String? ?? '';

              return FutureBuilder<DocumentSnapshot>(
                future: _firestore.collection('dating_waitlist_sober_dating').doc(otherUid).get(),
                builder: (context, userSnap) {
                  final userData = userSnap.data?.data() as Map<String, dynamic>? ?? {};
                  final name = userData['fullName']?.toString() ?? 'User';
                  final photo = userData['profilePhotoUrl']?.toString() ?? '';

                  final convo = _ConversationData(
                    uid: otherUid,
                    fullName: name,
                    image: photo,
                    messages: [lastText],
                  );

                  return _ConversationTile(
                    conversation: convo,
                    lastMessage: lastText,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => _MessageDetailPage(
                            conversation: convo,
                            threadId: threadId,
                            service: _service,
                            userPrompts: _promptCategories,
                            isPremium: _isPremium,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  // ── Shared helpers ──────────────────────────────────────────────────

  Widget _buildLoadingTab(String label) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            height: 26,
            width: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(_pink),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            label,
            style: AppTheme.bodyMedium.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorTab(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _surfaceBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: _pinkSoft),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Message thread detail page
// ═══════════════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════════════
// Conversation tile — image + name / latest message
// ═══════════════════════════════════════════════════════════════════════

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.lastMessage,
    required this.onTap,
  });

  final _ConversationData conversation;
  final String lastMessage;
  final VoidCallback onTap;

  static const Color _surface = Color(0xFF12162B);
  static const Color _surfaceBorder = Color(0xFF2A2F4A);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _surfaceBorder),
          ),
          child: Row(
            children: [
              _AvatarThumb(
                label: conversation.fullName,
                image: conversation.image,
                size: 52,
                borderRadius: 18,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conversation.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Profile card — new layout
// Row 1: image + (compatibility badge, name + age)
// Row 2: description
// ═══════════════════════════════════════════════════════════════════════

class _SoberDatingProfileCard extends StatelessWidget {
  const _SoberDatingProfileCard({required this.profile});

  final _ProfileData profile;

  static const Color _surface = Color(0xFF12162B);
  static const Color _surfaceBorder = Color(0xFF2A2F4A);
  static const Color _pink = Color(0xFFEC4899);
  static const Color _pinkSoft = Color(0xFFF9A8D4);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: image + info
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AvatarThumb(
                  label: profile.fullName,
                  image: profile.image,
                  size: 96,
                  borderRadius: 20,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Compatibility banner
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _pink.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.favorite_rounded,
                              size: 14,
                              color: _pinkSoft,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${profile.matchCompatibility}% ${profile.matchDescription}',
                              style: AppTheme.caption.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Name + age
                      Text(
                        '${profile.fullName}, ${profile.age}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.bodyLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 24,
                        ),
                      ),
                      // Birth date
                      if ((profile.answers['date_of_birth'] ?? '').isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            _formatDob(profile.answers['date_of_birth']!),
                            style: AppTheme.caption.copyWith(
                              color: _pinkSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Row 2: description
          Text(
            profile.description,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.76),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDob(String dob) {
    final parsed = DateTime.tryParse(dob);
    if (parsed == null) return dob;
    return DateFormat('MMM dd, yyyy').format(parsed);
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Match card — grid layout
// Image (80%), name + age, days ago
// ═══════════════════════════════════════════════════════════════════════

class _SoberDatingMatchCard extends StatelessWidget {
  const _SoberDatingMatchCard({required this.match});

  final _MatchData match;

  static const Color _surface = Color(0xFF12162B);
  static const Color _surfaceBorder = Color(0xFF2A2F4A);
  static const Color _pinkSoft = Color(0xFFF9A8D4);

  String _daysAgoLabel() {
    final likedDate = DateTime.tryParse(match.likedDate);
    if (likedDate == null) return '';
    final now = DateTime.now();
    final diff = now.difference(likedDate).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return '1 day ago';
    return '$diff days ago';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image — 80% of card height
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: _AvatarThumb(
                label: match.fullName,
                image: match.image,
                size: double.infinity,
                borderRadius: 18,
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Name + age + days ago — 20%
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${match.fullName}, ${match.age}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _daysAgoLabel(),
                    style: AppTheme.caption.copyWith(
                      color: _pinkSoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Message detail page
// Top: user icon + menu (report / block)
// Middle: chat messages
// Bottom: input + options icon + send icon
// ═══════════════════════════════════════════════════════════════════════

class _MessageDetailPage extends StatefulWidget {
  const _MessageDetailPage({
    required this.conversation,
    required this.threadId,
    required this.service,
    required this.userPrompts,
    this.isPremium = false,
  });

  final _ConversationData conversation;
  final String threadId;
  final SoberDatingService service;
  final List<_PromptData> userPrompts;
  final bool isPremium;

  @override
  State<_MessageDetailPage> createState() => _MessageDetailPageState();
}

class _MessageDetailPageState extends State<_MessageDetailPage> {
  static const Color _pink = Color(0xFFEC4899);
  static const Color _pinkSoft = Color(0xFFF9A8D4);
  static const Color _surface = Color(0xFF12162B);
  static const Color _surfaceBorder = Color(0xFF2A2F4A);
  static const Color _surfaceRaised = Color(0xFF1A2038);

  final TextEditingController _inputController = TextEditingController();
  bool _showOptions = false;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final convo = widget.conversation;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar: user icon + name … menu ──
            Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 4),
                  _AvatarThumb(
                    label: convo.fullName,
                    image: convo.image,
                    size: 40,
                    borderRadius: 14,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      convo.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                    color: _surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: _surfaceBorder),
                    ),
                    onSelected: (value) => _handleMenuAction(value),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'report',
                        child: Row(
                          children: [
                            const Icon(Icons.flag_outlined, color: Colors.white70, size: 20),
                            const SizedBox(width: 10),
                            Text('Report conversation',
                              style: AppTheme.bodyMedium.copyWith(color: Colors.white)),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'block',
                        child: Row(
                          children: [
                            const Icon(Icons.block_rounded, color: Colors.redAccent, size: 20),
                            const SizedBox(width: 10),
                            Text('Block user',
                              style: AppTheme.bodyMedium.copyWith(color: Colors.redAccent)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Middle: message list (real-time) ──
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: widget.service.streamMessages(widget.threadId),
                builder: (context, snapshot) {
                  final messages = snapshot.data ?? [];
                  if (messages.isEmpty) {
                    return Center(
                      child: Text(
                        'Say hello!',
                        style: AppTheme.bodyMedium.copyWith(
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    reverse: false,
                    itemCount: messages.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMine = msg['fromUid'] == uid;
                      final text = msg['text'] as String? ?? '';

                      return Align(
                        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * 0.75,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isMine ? _pink : _surfaceRaised,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: isMine ? _pink : _surfaceBorder),
                            ),
                            child: Text(text,
                              style: AppTheme.bodyMedium.copyWith(color: Colors.white)),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // ── Options popup (above input bar) ──
            if (_showOptions)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _surfaceBorder),
                ),
                child: Column(
                  children: [
                    _buildOptionItem(
                      icon: Icons.mic_rounded,
                      label: 'Send voice message',
                      onTap: () {
                        setState(() => _showOptions = false);
                        if (!widget.isPremium) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Voice messages are a premium feature. Upgrade to unlock.')),
                          );
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Voice recording coming soon.')),
                        );
                      },
                    ),
                    _buildOptionItem(
                      icon: Icons.favorite_outline_rounded,
                      label: 'Send gratitude prompt',
                      onTap: () {
                        setState(() => _showOptions = false);
                        _showGratitudePromptPicker();
                      },
                    ),
                  ],
                ),
              ),

            // ── Bottom: input + option icon + send ──
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
                ),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _showOptions = !_showOptions),
                    child: Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: _showOptions ? _pink.withValues(alpha: 0.2) : _surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _surfaceBorder),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        _showOptions ? Icons.close_rounded : Icons.add_circle_outline_rounded,
                        color: _pinkSoft,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _surfaceBorder),
                      ),
                      child: TextField(
                        controller: _inputController,
                        style: AppTheme.bodyMedium.copyWith(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          hintStyle: AppTheme.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _sendTextMessage,
                    child: Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: _pink,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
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

  Future<void> _sendTextMessage() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _inputController.clear();
    await widget.service.sendMessage(
      toUid: widget.conversation.uid,
      text: text,
    );
  }

  Future<void> _handleMenuAction(String action) async {
    if (action == 'report') {
      final reasonController = TextEditingController();
      final reason = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20, 20, 20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Report Conversation',
                  style: AppTheme.headingMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Let us know why you are reporting ${widget.conversation.fullName}.',
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonController,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Describe the reason for reporting...',
                    hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
                    filled: true,
                    fillColor: AppTheme.backgroundColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: _surfaceBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: _surfaceBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _pink),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final text = reasonController.text.trim();
                      Navigator.pop(ctx, text.isEmpty ? 'No reason provided' : text);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Submit Report',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
      reasonController.dispose();

      if (reason == null) return; // dismissed

      await widget.service.reportConversation(
        reportedUid: widget.conversation.uid,
        reportedName: widget.conversation.fullName,
        reason: reason,
      );
      final emailUri = Uri(
        scheme: 'mailto',
        path: 'bleu@sobersynq.org',
        queryParameters: {
          'subject': 'Sober Dating Report: ${widget.conversation.fullName}',
          'body': 'Reported user: ${widget.conversation.fullName} (${widget.conversation.uid})\n'
              'Reported by: ${FirebaseAuth.instance.currentUser?.uid ?? "unknown"}\n'
              'Thread: ${widget.threadId}\n'
              'Reason: $reason',
        },
      );
      try {
        await launchUrl(emailUri);
      } catch (_) {
        // Email client may not be available
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conversation reported. Thank you.')),
        );
      }
    } else if (action == 'block') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _surface,
          title: Text('Block ${widget.conversation.fullName}?',
              style: const TextStyle(color: Colors.white)),
          content: Text(
            'This will delete your conversation and prevent future messages.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Block', style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await widget.service.blockUser(widget.conversation.uid);
        if (mounted) {
          Navigator.of(context).pop(); // Go back to messages list
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User blocked')),
          );
        }
      }
    }
  }

  Future<void> _showGratitudePromptPicker() async {
    final answeredPrompts = widget.userPrompts
        .where((p) => p.answer.isNotEmpty)
        .toList();

    if (answeredPrompts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Answer some prompts first!')),
      );
      return;
    }

    final selected = await showModalBottomSheet<_PromptData>(
      context: context,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Send a Gratitude Prompt',
                  style: AppTheme.headingMedium.copyWith(
                    color: Colors.white, fontWeight: FontWeight.w800),
                ),
              ),
              ...answeredPrompts.take(10).map((p) => ListTile(
                title: Text(p.question,
                    style: AppTheme.bodyMedium.copyWith(color: Colors.white)),
                subtitle: Text(p.answer,
                    style: AppTheme.caption.copyWith(color: _pinkSoft),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => Navigator.pop(ctx, p),
              )),
            ],
          ),
        );
      },
    );

    if (selected != null) {
      final text = 'Gratitude Prompt: ${selected.question}\n\nMy answer: ${selected.answer}';
      await widget.service.sendMessage(
        toUid: widget.conversation.uid,
        text: text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gratitude prompt sent!')),
        );
      }
    }
  }

  Widget _buildOptionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: _pinkSoft, size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Avatar thumb (shared)
// ═══════════════════════════════════════════════════════════════════════

class _AvatarThumb extends StatelessWidget {
  const _AvatarThumb({
    required this.label,
    required this.image,
    required this.size,
    required this.borderRadius,
    this.fit = BoxFit.cover,
  });

  final String label;
  final String image;
  final double size;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final dimension = size.isFinite ? size : double.infinity;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        height: dimension,
        width: dimension,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF472B6), Color(0xFFBE185D)],
          ),
        ),
        child: image.isNotEmpty ? _buildImage() : _buildFallback(),
      ),
    );
  }

  Widget _buildImage() {
    if (image.startsWith('http://') || image.startsWith('https://')) {
      return Image.network(
        image,
        fit: fit,
        errorBuilder: (_, __, ___) => _buildFallback(),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildLoadingState();
        },
      );
    }

    return Image.asset(
      image,
      fit: fit,
      errorBuilder: (_, __, ___) => _buildFallback(),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: SizedBox(
        height: 24,
        width: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      ),
    );
  }

  Widget _buildFallback() {
    final parts = label.trim().split(RegExp(r'\s+'));
    final initials = parts.take(2).map((part) => part[0]).join().toUpperCase();

    return Center(
      child: Text(
        initials,
        style: AppTheme.headingMedium.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Data models
// ═══════════════════════════════════════════════════════════════════════

class _ProfileData {
  const _ProfileData({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.image,
    required this.description,
    required this.matchCompatibility,
    required this.matchDescription,
    required this.age,
    required this.answers,
    this.whyYouMatch = const [],
  });

  factory _ProfileData.fromJson(Map<String, dynamic> json) {
    final answersRaw = json['answers'] as Map<String, dynamic>? ?? {};
    return _ProfileData(
      uid: json['uid'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      image: json['image'] as String? ?? '',
      description: json['description'] as String? ?? '',
      matchCompatibility: (json['match_compatibility'] as num?)?.toInt() ?? 0,
      matchDescription: json['match_description'] as String? ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      answers: answersRaw.map((k, v) => MapEntry(k, v.toString())),
      whyYouMatch:
          (json['why_you_match'] as List<dynamic>? ?? const <dynamic>[])
              .map((item) => item.toString())
              .toList(),
    );
  }

  final String uid;
  final String firstName;
  final String lastName;
  final String image;
  final String description;
  final int matchCompatibility;
  final String matchDescription;
  final int age;
  final Map<String, String> answers;
  final List<String> whyYouMatch;

  String get fullName => '$firstName $lastName';
}

class _MatchData {
  const _MatchData({
    this.uid = '',
    required this.fullName,
    required this.image,
    required this.age,
    required this.likedDate,
    this.answers = const {},
    this.description = '',
  });

  factory _MatchData.fromJson(Map<String, dynamic> json) {
    return _MatchData(
      uid: json['uid'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      image: json['image'] as String? ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      likedDate: json['likedDate'] as String? ?? '',
    );
  }

  final String uid;
  final String fullName;
  final String image;
  final int age;
  final String likedDate;
  final Map<String, String> answers;
  final String description;
}

class _ConversationData {
  const _ConversationData({
    this.uid = '',
    required this.fullName,
    required this.image,
    required this.messages,
  });

  factory _ConversationData.fromJson(Map<String, dynamic> json) {
    return _ConversationData(
      uid: json['uid'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      image: json['image'] as String? ?? '',
      messages: (json['messages'] as List<dynamic>? ?? const <dynamic>[])
          .map((m) => m.toString())
          .toList(),
    );
  }

  final String uid;
  final String fullName;
  final String image;
  final List<String> messages;
}

class _PromptData {
  const _PromptData({
    required this.id,
    required this.category,
    required this.question,
    this.answer = '',
  });

  factory _PromptData.fromJson(Map<String, dynamic> json) {
    return _PromptData(
      id: json['id'] as String? ?? '',
      category: json['category'] as String? ?? '',
      question: (json['question'] ?? json['prompt']) as String? ?? '',
      answer: json['answer'] as String? ?? '',
    );
  }

  final String id;
  final String category;
  final String question;
  final String answer;

  _PromptData copyWith({
    String? id,
    String? category,
    String? question,
    String? answer,
  }) {
    return _PromptData(
      id: id ?? this.id,
      category: category ?? this.category,
      question: question ?? this.question,
      answer: answer ?? this.answer,
    );
  }
}
