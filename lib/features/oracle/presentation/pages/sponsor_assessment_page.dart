import 'dart:convert';
import 'dart:math';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_background.dart';

class SponsorAssessmentPage extends StatefulWidget {
  const SponsorAssessmentPage({super.key});

  @override
  State<SponsorAssessmentPage> createState() => _SponsorAssessmentPageState();
}

class _SponsorAssessmentPageState extends State<SponsorAssessmentPage>
    with SingleTickerProviderStateMixin {
  static const String _endpoint = String.fromEnvironment(
    'SPONSOR_ASSESSMENT_ENDPOINT',
    defaultValue:
        'https://us-central1-sober-synq.cloudfunctions.net/analyzeSponsorAssessment',
  );

  String _section = 'intro';
  int _current = 0;
  final Map<int, String> _answers = {};
  Map<String, dynamic>? _result;
  bool _loading = false;
  bool _showCompletionCelebration = false;
  bool _didPlayResultCelebration = false;
  late final AnimationController _fireworksOverlayController;
  late final List<_FireworkBurst> _fireworkBursts;
  final AudioPlayer _celebrationPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _fireworksOverlayController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _fireworkBursts = _buildFireworkBursts();
    _celebrationPlayer.setPlayerMode(PlayerMode.lowLatency);
  }

  @override
  void dispose() {
    _fireworksOverlayController.dispose();
    _celebrationPlayer.dispose();
    super.dispose();
  }

  String _normalizeKey(String key) {
    return key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  dynamic _getAny(Map<String, dynamic> raw, List<String> candidates) {
    final target = candidates.map(_normalizeKey).toSet();
    for (final entry in raw.entries) {
      if (target.contains(_normalizeKey(entry.key))) return entry.value;
    }
    return null;
  }

  List<String> _stringList(dynamic value) {
    if (value is List) {
      return value
          .map((e) => e.toString())
          .where((s) => s.trim().isNotEmpty)
          .toList();
    }
    return <String>[];
  }

  Map<String, dynamic> _normalizeSponsorResult(
    Map<String, dynamic> raw, {
    String? rawBody,
  }) {
    return <String, dynamic>{
      'readinessLevel':
          (_getAny(raw, const [
                    'readinessLevel',
                    'readiness_level',
                    'readiness',
                  ]) ??
                  '')
              .toString(),
      'summary':
          (_getAny(raw, const [
                    'summary',
                    'overallSummary',
                    'overall_summary',
                  ]) ??
                  '')
              .toString(),
      'strengths': _stringList(_getAny(raw, const ['strengths', 'pros'])),
      'growthAreas': _stringList(
        _getAny(raw, const [
          'growthAreas',
          'growth_areas',
          'areasForGrowth',
          'areas_for_growth',
        ]),
      ),
      'specificConcerns': _stringList(
        _getAny(raw, const [
          'specificConcerns',
          'specific_concerns',
          'concerns',
        ]),
      ),
      'recommendations': _stringList(
        _getAny(raw, const ['recommendations', 'nextSteps', 'next_steps']),
      ),
      'suggestedSponseeLimit':
          (_getAny(raw, const [
                    'suggestedSponseeLimit',
                    'suggested_sponsee_limit',
                    'sponseeLimit',
                    'sponsee_limit',
                  ]) ??
                  '')
              .toString(),
      'retakeTimeline':
          (_getAny(raw, const [
                    'retakeTimeline',
                    'retake_timeline',
                    'retakeIn',
                    'retake_in',
                  ]) ??
                  '')
              .toString(),
      if (rawBody != null) 'rawBody': rawBody,
    };
  }

  List<Map<String, dynamic>> _analysisData() {
    return _questions.asMap().entries.map((entry) {
      final idx = entry.key;
      final q = entry.value;
      final answerId = _answers[idx];
      final option = (q['options'] as List)
          .cast<Map<String, dynamic>>()
          .firstWhere(
            (o) => o['id'] == answerId,
            orElse: () => const {'text': 'Not answered', 'flag': 'none'},
          );
      return {
        'category': q['category'],
        'question': q['question'],
        'answer': option['text'],
        'flag': option['flag'],
      };
    }).toList();
  }

  Map<String, dynamic> _analyzeLocally() {
    final responses = _analysisData();

    final positive = <String>{
      'service',
      'boundary',
      'realistic',
      'collaborative',
      'healthy',
      'flexible',
      'reflection',
      'growth',
      'coachable',
      'wise',
      'active',
      'moderate',
      'check_confidence',
      'check_humble',
      'check_honest',
      'check_aware',
      'check_open',
    };

    final mildNegative = <String>{
      'neutral',
      'mixed',
      'rationalization',
      'validation',
      'external',
      'avoidant',
      'control',
      'rigid',
    };

    final negative = <String>{
      'ego',
      'burnout',
      'no_boundary',
      'boundary_issue',
      'capacity_issue',
      'favoritism',
      'avoidance',
      'authoritarian',
      'codependent',
      'boundary_blur',
      'concerning',
      'stagnant',
      'denial',
      'dangerous',
      'defensive',
      'resistant',
    };

    final severe = <String>{'dangerous', 'no_boundary'};

    int score = 0;
    int severeCount = 0;
    final flagCounts = <String, int>{};
    final categoryCounts = <String, int>{};

    for (final r in responses) {
      final flag = (r['flag'] ?? '').toString();
      final category = (r['category'] ?? '').toString();
      flagCounts[flag] = (flagCounts[flag] ?? 0) + 1;
      categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;

      if (severe.contains(flag)) {
        severeCount += 1;
      }

      if (positive.contains(flag)) {
        score += 2;
      } else if (negative.contains(flag)) {
        score -= severe.contains(flag) ? 3 : 2;
      } else if (mildNegative.contains(flag)) {
        score -= 1;
      } else {
        // Unknown flags stay neutral.
      }
    }

    final boundarySignals =
        (flagCounts['boundary'] ?? 0) +
        (flagCounts['realistic'] ?? 0) +
        (flagCounts['healthy'] ?? 0);
    final egoSignals =
        (flagCounts['ego'] ?? 0) + (flagCounts['validation'] ?? 0);
    final burnoutSignals =
        (flagCounts['burnout'] ?? 0) +
        (flagCounts['capacity_issue'] ?? 0) +
        (flagCounts['no_boundary'] ?? 0);

    String readinessLevel;
    if (severeCount >= 2 || score <= -10) {
      readinessLevel = 'Not Ready Yet';
    } else if (score <= 8) {
      readinessLevel = 'Developing';
    } else {
      readinessLevel = 'Ready';
    }

    final strengths = <String>[];
    if (boundarySignals >= 3) {
      strengths.add('You show healthy boundaries and realistic capacity.');
    }
    if ((flagCounts['service'] ?? 0) >= 2) {
      strengths.add('Your motivation leans toward service over ego.');
    }
    if ((flagCounts['collaborative'] ?? 0) >= 2) {
      strengths.add(
        'You demonstrate a collaborative, autonomy-respecting style.',
      );
    }
    if ((flagCounts['active'] ?? 0) + (flagCounts['moderate'] ?? 0) >= 2) {
      strengths.add('Your recovery appears active and engaged.');
    }
    if (strengths.isEmpty) {
      strengths.add('You completed a thorough, honest self-check-in.');
    }

    final growthAreas = <String>[];
    if (egoSignals >= 2) {
      growthAreas.add(
        'Reduce ego-driven sponsorship impulses; keep it about service.',
      );
    }
    if (burnoutSignals >= 2) {
      growthAreas.add(
        'Tighten capacity limits to prevent overextension and burnout.',
      );
    }
    if ((flagCounts['codependent'] ?? 0) >= 1 ||
        (flagCounts['boundary_blur'] ?? 0) >= 1) {
      growthAreas.add(
        'Clarify relationship boundaries to avoid codependency or blurred roles.',
      );
    }
    if ((flagCounts['authoritarian'] ?? 0) >= 1 ||
        (flagCounts['rigid'] ?? 0) >= 2 ||
        (flagCounts['control'] ?? 0) >= 1) {
      growthAreas.add(
        'Practice flexibility and collaboration over control or rigidity.',
      );
    }
    if (growthAreas.isEmpty) {
      growthAreas.add('Continue strengthening consistency and communication.');
    }

    final concerns = <String>[];
    if (severeCount > 0) {
      concerns.add(
        'One or more answers suggest high risk if you take on sponsees too soon.',
      );
    }
    if ((flagCounts['dangerous'] ?? 0) > 0) {
      concerns.add(
        'Consider re-engaging with your own sponsor before sponsoring others.',
      );
    }
    if (concerns.isEmpty && readinessLevel != 'Ready') {
      concerns.add(
        'Some areas look workable, but benefit from more stability first.',
      );
    }

    final recommendations = <String>[];
    if (readinessLevel == 'Not Ready Yet') {
      recommendations.add(
        'Pause sponsoring for now; focus on stabilizing your own program.',
      );
      recommendations.add(
        'Discuss these results with your sponsor and set a 30-60 day plan.',
      );
      recommendations.add(
        'Retake the assessment after consistent meeting + step work.',
      );
    } else if (readinessLevel == 'Developing') {
      recommendations.add(
        'Start with 1 sponsee (or co-sponsor) and set clear boundaries.',
      );
      recommendations.add(
        'Create a simple sponsorship structure (check-ins, meeting cadence, expectations).',
      );
      recommendations.add(
        'Retake in 30 days and adjust capacity based on reality.',
      );
    } else {
      recommendations.add(
        'Start small (1-2 sponsees) and review your capacity monthly.',
      );
      recommendations.add('Keep anonymity, autonomy, and boundaries central.');
      recommendations.add('Retake in 60-90 days as your load changes.');
    }

    String suggestedSponseeLimit;
    if (readinessLevel == 'Not Ready Yet') {
      suggestedSponseeLimit = '0';
    } else if (readinessLevel == 'Developing') {
      suggestedSponseeLimit = boundarySignals >= 3 ? '1-2' : '1';
    } else {
      suggestedSponseeLimit = burnoutSignals >= 1 ? '1-2' : '2-3';
    }

    String retakeTimeline;
    if (readinessLevel == 'Not Ready Yet') {
      retakeTimeline = '4-8 weeks';
    } else if (readinessLevel == 'Developing') {
      retakeTimeline = '30 days';
    } else {
      retakeTimeline = '60-90 days';
    }

    final summary = readinessLevel == 'Ready'
        ? 'You show solid readiness markers: service-oriented motivation, boundaries, and an engaged program. Start small and keep the structure clean.'
        : readinessLevel == 'Developing'
        ? 'You have real strengths, but a few areas need tightening (capacity, boundaries, or flexibility). With a small, structured start, you can build safely.'
        : 'Right now, some responses suggest risk (overextension, ego/rigidity, or program gaps). Focus on stabilizing your recovery first, then reassess.';

    return {
      'readinessLevel': readinessLevel,
      'summary': summary,
      'strengths': strengths,
      'growthAreas': growthAreas,
      'specificConcerns': concerns,
      'recommendations': recommendations,
      'suggestedSponseeLimit': suggestedSponseeLimit,
      'retakeTimeline': retakeTimeline,
      'analysisMode': 'local',
      'score': score,
      'severeCount': severeCount,
    };
  }

  Future<void> _analyze() async {
    setState(() => _loading = true);
    try {
      // Prefer server-side analysis when available (gives richer output),
      // but always fall back to a local, offline-safe analysis so the feature
      // works even if the endpoint is missing/unavailable.
      final user = FirebaseAuth.instance.currentUser;
      final token = await user?.getIdToken();

      if (token != null && token.isNotEmpty) {
        final resp = await http.post(
          Uri.parse(_endpoint),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'responses': _analysisData()}),
        );

        final body = resp.body;
        if (resp.statusCode == 200) {
          final decoded = jsonDecode(body);
          if (decoded is Map<String, dynamic>) {
            setState(
              () =>
                  _result = _normalizeSponsorResult(decoded, rawBody: body)
                    ..putIfAbsent('analysisMode', () => 'server'),
            );
            return;
          }
        }
      }

      setState(() => _result = _analyzeLocally());
    } catch (e) {
      setState(() {
        final local = _analyzeLocally();
        local['analysisMode'] = 'local_fallback';
        local['debug'] = e.toString();
        local['endpoint'] = _endpoint;
        _result = local;
      });
    } finally {
      setState(() => _loading = false);
      if (_result != null && !_didPlayResultCelebration) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _playResultCelebration();
        });
      }
    }
  }

  Future<Duration> _playCelebrationSound() async {
    AssetSource? source;
    try {
      await _celebrationPlayer.stop();
      const candidates = <String>[
        'assets/audio/fireworks.mp3',
        'assets/audio/fireworks.wav',
        'assets/audio/celebration.mp3',
        'assets/audio/celebration.wav',
      ];

      for (final assetPath in candidates) {
        try {
          await rootBundle.load(assetPath);
          final relative = assetPath.replaceFirst('assets/', '');
          source = AssetSource(relative);
          break;
        } catch (_) {
          // Keep trying candidates.
        }
      }
    } catch (_) {
      // Fall through to alert sound.
    }

    if (source != null) {
      try {
        await _celebrationPlayer.setReleaseMode(ReleaseMode.stop);
        await _celebrationPlayer.play(source, volume: 1.0);
        final reported = await _celebrationPlayer.getDuration();
        final soundDuration = (reported != null && reported.inMilliseconds > 0)
            ? reported
            : const Duration(milliseconds: 4200);
        return Duration(
          milliseconds: soundDuration.inMilliseconds.clamp(1800, 12000),
        );
      } catch (_) {
        // Continue to system-sound fallback.
      }
    }

    Future<void>(() async {
      try {
        await SystemSound.play(SystemSoundType.alert);
        await Future.delayed(const Duration(milliseconds: 180));
        await SystemSound.play(SystemSoundType.alert);
        await Future.delayed(const Duration(milliseconds: 220));
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    });
    return const Duration(milliseconds: 900);
  }

  Future<void> _playResultCelebration() async {
    if (!mounted ||
        _loading ||
        _showCompletionCelebration ||
        _didPlayResultCelebration) {
      return;
    }

    _didPlayResultCelebration = true;
    setState(() => _showCompletionCelebration = true);

    final soundDuration = await _playCelebrationSound();
    final fireworksDuration = Duration(
      milliseconds: soundDuration.inMilliseconds.clamp(1800, 12000),
    );
    _fireworksOverlayController.duration = fireworksDuration;
    _fireworksOverlayController.stop();
    _fireworksOverlayController.forward(from: 0);
    await Future.delayed(fireworksDuration);

    if (!mounted) return;
    setState(() => _showCompletionCelebration = false);
  }

  void _reset() {
    setState(() {
      _section = 'intro';
      _current = 0;
      _answers.clear();
      _result = null;
      _loading = false;
      _showCompletionCelebration = false;
      _didPlayResultCelebration = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _buildLoading();
    if (_result != null) return _buildResults();
    if (_section == 'intro') return _buildIntro();
    return _buildAssessment();
  }

  Widget _buildIntro() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Sponsor Readiness'),
      ),
      body: CustomBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sponsor Readiness Assessment',
                  style: AppTheme.headingLarge.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'A quick, private check-in to help you evaluate readiness to sponsor and identify growth areas.',
                  style: AppTheme.bodyLarge.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                _card(
                  title: 'What This Evaluates',
                  icon: Icons.fact_check_outlined,
                  bullets: const [
                    'Motivation (service vs. ego)',
                    'Capacity (boundaries, realistic limits)',
                    'Authority style (collaborative vs. rigid)',
                    'Self-awareness and humility',
                    'Emotional maturity',
                    'Recovery quality (ongoing work)',
                  ],
                ),
                const SizedBox(height: 12),
                _card(
                  title: 'Notes',
                  icon: Icons.info_outline,
                  bullets: const [
                    'Private: results stay on your device unless you share.',
                    'Not pass/fail: developmental feedback.',
                    '~30 questions • ~10–15 minutes',
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => setState(() => _section = 'assessment'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.buttonColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Begin Assessment',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card({
    required String title,
    required IconData icon,
    required List<String> bullets,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.textPrimary, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTheme.bodyLarge.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...bullets.map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.circle,
                      size: 8,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      b,
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textSecondary,
                      ),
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

  Widget _buildLoading() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Analyzing'),
      ),
      body: CustomBackground(
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor.withOpacity(0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppTheme.buttonColor),
                const SizedBox(height: 12),
                Text(
                  'Analyzing your responses…',
                  style: AppTheme.bodyLarge.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'This will take a moment.',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAssessment() {
    final q = _questions[_current];
    final selected = _answers[_current];
    final progress = (_current + 1) / _questions.length;
    final category = (q['category'] ?? '').toString();
    final options = (q['options'] as List).asMap().entries.map((entry) {
      final i = entry.key;
      final opt = (entry.value as Map).cast<String, dynamic>();
      final style = _styleForOption(
        flag: (opt['flag'] ?? '').toString(),
        text: (opt['text'] ?? '').toString(),
        category: category,
        index: i,
      );
      return _AssessmentOption(
        id: (opt['id'] ?? i.toString()).toString(),
        option: AnswerOption(
          text: (opt['text'] ?? '').toString(),
          icon: style.icon,
          accent: style.accent,
        ),
      );
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Sponsor Readiness',
          style: AppTheme.bodyLarge.copyWith(
            color: Colors.white.withOpacity(0.94),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: PremiumBackground(
        child: Stack(
          children: [
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  12,
                  MediaQuery.of(context).padding.top + kToolbarHeight + 6,
                  12,
                  10,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Question ${_current + 1} of ${_questions.length}',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppColors.textDim,
                          ),
                        ),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: progress),
                          duration: const Duration(milliseconds: 220),
                          builder: (context, value, _) => Text(
                            '${(value * 100).round()}% Complete',
                            style: AppTheme.bodyMedium.copyWith(
                              color: AppColors.textDim,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    GlowProgressBar(value: progress),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0x806E68C9),
                          width: 1.1,
                        ),
                        color: Colors.white.withOpacity(0.05),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CategoryPill(
                            icon: _categoryIconFor(category),
                            text: category,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _formatAssessmentQuestion(
                              (q['question'] ?? '').toString(),
                            ),
                            style: AppTheme.headingLarge.copyWith(
                              color: AppColors.text,
                              fontSize: 20,
                              height: 1.18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        removeBottom: true,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(top: 0, bottom: 4),
                          itemCount: options.length,
                          itemBuilder: (context, index) {
                            final entry = options[index];
                            return AnswerCard(
                              option: entry.option,
                              selected: selected == entry.id,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _answers[_current] = entry.id);
                              },
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: GlassButton(
                            label: 'Previous',
                            onTap: _current == 0
                                ? null
                                : () => setState(() => _current--),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GlassButton(
                            label: _current == _questions.length - 1
                                ? 'Complete'
                                : 'Next ->',
                            primary: true,
                            onTap: selected == null
                                ? null
                                : () {
                                    if (_current == _questions.length - 1) {
                                      _analyze();
                                    } else {
                                      setState(() => _current++);
                                    }
                                  },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionCelebrationOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _fireworksOverlayController,
          builder: (context, _) {
            return CustomPaint(
              painter: _FireworksPainter(
                progress: _fireworksOverlayController.value,
                bursts: _fireworkBursts,
              ),
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
  }

  List<_FireworkBurst> _buildFireworkBursts() {
    const palette = <Color>[
      Color(0xFFFFD166),
      Color(0xFF5DE2FF),
      Color(0xFFFF5D8F),
      Color(0xFF73F4C8),
      Color(0xFFB07CFF),
    ];

    final rng = Random(77);
    const totalBursts = 26;
    final list = <_FireworkBurst>[];

    for (var i = 0; i < totalBursts; i++) {
      final start = 0.04 + ((i / (totalBursts - 1)) * 0.92);
      final x = 0.10 + (rng.nextDouble() * 0.80);
      final y = 0.14 + (rng.nextDouble() * 0.42);
      final particles = 22 + rng.nextInt(15);
      list.add(
        _FireworkBurst(
          x: x,
          y: y,
          start: start,
          color: palette[i % palette.length],
          particles: particles,
        ),
      );
    }
    return list;
  }

  String _formatAssessmentQuestion(String question) {
    final trimmed = question.trim();
    if (trimmed.contains('...')) {
      return trimmed.replaceAll('... ', '...\n');
    }
    if (trimmed.length > 54 && trimmed.contains(', ')) {
      final idx = trimmed.indexOf(', ');
      return '${trimmed.substring(0, idx + 1)}\n${trimmed.substring(idx + 2)}';
    }
    return trimmed;
  }

  IconData _categoryIconFor(String category) {
    final c = category.toLowerCase();
    if (c.contains('motivation')) return Icons.local_fire_department_rounded;
    if (c.contains('capacity')) return Icons.speed_rounded;
    if (c.contains('authority')) return Icons.shield_rounded;
    if (c.contains('self')) return Icons.psychology_alt_rounded;
    if (c.contains('emotional')) return Icons.mood_rounded;
    if (c.contains('quality') || c.contains('consistency')) {
      return Icons.event_available_rounded;
    }
    if (c.contains('relationship')) return Icons.link_rounded;
    return Icons.auto_awesome_rounded;
  }

  _OptionStyle _styleForOption({
    required String flag,
    required String text,
    required String category,
    required int index,
  }) {
    final f = flag.toLowerCase();
    final t = text.toLowerCase();
    final c = category.toLowerCase();

    if (t.contains('proud') || t.contains('trusted')) {
      return const _OptionStyle(Icons.shield_rounded, Color(0xFFB07CFF));
    }
    if (t.contains('uncomfortable')) {
      return const _OptionStyle(
        Icons.sentiment_dissatisfied_rounded,
        Color(0xFFF472B6),
      );
    }
    if (t.contains('motivated')) {
      return const _OptionStyle(Icons.rocket_launch_rounded, Color(0xFF5DE2FF));
    }
    if (t.contains('depends') || t.contains('actually doing')) {
      return const _OptionStyle(Icons.query_stats_rounded, Color(0xFF73F4C8));
    }

    if (f.contains('boundary') ||
        t.contains('boundary') ||
        t.contains('limits')) {
      return const _OptionStyle(Icons.shield_moon_rounded, Color(0xFF73F4C8));
    }
    if (f.contains('meeting') ||
        t.contains('meeting') ||
        t.contains('attendance')) {
      return const _OptionStyle(Icons.event_note_rounded, Color(0xFF6DD3FF));
    }
    if (f.contains('relationship') || t.contains('relationship')) {
      return const _OptionStyle(Icons.link_rounded, Color(0xFFB07CFF));
    }
    if (f.contains('concern') || f.contains('danger') || t.contains('risk')) {
      return const _OptionStyle(Icons.warning_amber_rounded, Color(0xFFF472B6));
    }

    final categoryPalettes = <String, List<_OptionStyle>>{
      'motivation': const [
        _OptionStyle(Icons.local_fire_department_rounded, Color(0xFFB07CFF)),
        _OptionStyle(Icons.sentiment_dissatisfied_rounded, Color(0xFFF472B6)),
        _OptionStyle(Icons.rocket_launch_rounded, Color(0xFF5DE2FF)),
        _OptionStyle(Icons.query_stats_rounded, Color(0xFF73F4C8)),
      ],
      'growth': const [
        _OptionStyle(Icons.trending_up_rounded, Color(0xFF5DE2FF)),
        _OptionStyle(Icons.psychology_alt_rounded, Color(0xFF73F4C8)),
        _OptionStyle(Icons.event_available_rounded, Color(0xFF6DD3FF)),
        _OptionStyle(Icons.shield_rounded, Color(0xFFB07CFF)),
      ],
      'concern': const [
        _OptionStyle(Icons.warning_amber_rounded, Color(0xFFF472B6)),
        _OptionStyle(Icons.link_off_rounded, Color(0xFFB07CFF)),
        _OptionStyle(Icons.help_outline_rounded, Color(0xFF6DD3FF)),
        _OptionStyle(Icons.report_problem_rounded, Color(0xFFF472B6)),
      ],
    };

    final key = categoryPalettes.keys.firstWhere(
      (value) => c.contains(value),
      orElse: () => '',
    );
    if (key.isNotEmpty) {
      final list = categoryPalettes[key]!;
      return list[index % list.length];
    }

    return const _OptionStyle(Icons.auto_awesome_rounded, Color(0xFF8B5CF6));
  }

  Widget _buildResults() {
    final r = _result ?? const <String, dynamic>{};
    List<dynamic> list(String k) =>
        (r[k] is List) ? (r[k] as List).cast<dynamic>() : const <dynamic>[];

    final readiness = (r['readinessLevel'] ?? '').toString();
    final summary = (r['summary'] ?? '').toString();
    final suggestedLimit = (r['suggestedSponseeLimit'] ?? '').toString();
    final retake = (r['retakeTimeline'] ?? '').toString();
    final debug = (r['debug'] ?? '').toString();

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const SizedBox.shrink(),
      ),
      body: Stack(
        children: [
          CustomBackground(
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _resultsHeader(readiness: readiness),
                    const SizedBox(height: 16),
                    if (summary.trim().isNotEmpty)
                      _sectionCard(
                        title: 'Summary',
                        iconAsset: 'assets/icons/results/summary.svg',
                        accent: const [Color(0xFF54F0FF), Color(0xFFB06CFF)],
                        child: Text(
                          summary,
                          style: AppTheme.bodyLarge.copyWith(
                            color: Colors.white.withOpacity(0.86),
                            height: 1.45,
                          ),
                        ),
                      ),
                    if (readiness.toLowerCase() == 'error') ...[
                      const SizedBox(height: 12),
                      _sectionCard(
                        title: 'Debug (share with dev)',
                        iconAsset: 'assets/icons/results/concerns.svg',
                        accent: const [Color(0xFFFF6AAE), Color(0xFFB06CFF)],
                        child: Text(
                          [
                            if ((r['endpoint'] ?? '').toString().isNotEmpty)
                              'Endpoint: ${(r['endpoint'] ?? '').toString()}',
                            if (debug.isNotEmpty) debug,
                          ].join('\n'),
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white.withOpacity(0.80),
                          ),
                        ),
                      ),
                    ],
                    if (list('strengths').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _sectionCard(
                        title: 'Strengths',
                        iconAsset: 'assets/icons/results/strengths.svg',
                        headerGlowColor: const Color(0xFF34D399),
                        accent: const [Color(0xFF6CFFB0), Color(0xFF54F0FF)],
                        child: _bullets(
                          items: list('strengths'),
                          bulletAsset: 'assets/icons/results/summary.svg',
                          bulletColor: const Color(0xFF34D399),
                          iconForItem: _strengthIconFor,
                          tintIcons: false,
                          iconOpacity: 0.96,
                          iconSize: 22,
                          glow: true,
                        ),
                      ),
                    ],
                    if (list('growthAreas').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _sectionCard(
                        title: 'Areas For Growth',
                        iconAsset: 'assets/icons/results/growth.svg',
                        headerGlowColor: const Color(0xFF22D3EE),
                        accent: const [Color(0xFF54F0FF), Color(0xFF4C8DFF)],
                        child: _bullets(
                          items: list('growthAreas'),
                          bulletAsset: 'assets/icons/results/growth.svg',
                          bulletColor: const Color(0xFF22D3EE),
                          iconForItem: _growthIconFor,
                          tintIcons: false,
                          iconOpacity: 0.96,
                          iconSize: 22,
                          glow: true,
                        ),
                      ),
                    ],
                    if (list('specificConcerns').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _sectionCard(
                        title: 'Specific Concerns',
                        iconAsset: 'assets/icons/results/concerns.svg',
                        headerGlowColor: const Color(0xFFF472B6),
                        accent: const [Color(0xFFFF6AAE), Color(0xFFB06CFF)],
                        child: _bullets(
                          items: list('specificConcerns'),
                          bulletAsset: 'assets/icons/results/concerns.svg',
                          bulletColor: const Color(0xFFF472B6),
                          iconForItem: _concernIconFor,
                          tintIcons: false,
                          iconOpacity: 0.96,
                          iconSize: 22,
                          glow: true,
                        ),
                      ),
                    ],
                    if (list('recommendations').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _sectionCard(
                        title: 'Recommendations',
                        iconAsset: 'assets/icons/results/recommendations.svg',
                        accent: const [Color(0xFF6CFFB0), Color(0xFF54F0FF)],
                        child: Column(
                          children: list('recommendations')
                              .map(
                                (it) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _miniCard(
                                    accent: const [
                                      Color(0xFF54F0FF),
                                      Color(0xFFB06CFF),
                                    ],
                                    iconAsset:
                                        'assets/icons/results/summary.svg',
                                    text: it.toString(),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _metricCard(
                            label: 'Suggested Limit',
                            value: suggestedLimit,
                            accent: _readinessAccent(readiness),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _metricCard(
                            label: 'Retake In',
                            value: retake,
                            accent: const [
                              Color(0xFF54F0FF),
                              Color(0xFFB06CFF),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _gradientButton(
                      label: 'Take Assessment Again',
                      onPressed: _reset,
                      colors: const [Color(0xFFB06CFF), Color(0xFF54F0FF)],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_showCompletionCelebration) _buildCompletionCelebrationOverlay(),
        ],
      ),
    );
  }

  Widget _resultsHeader({required String readiness}) {
    final subtitle = _readinessSubtitle(readiness);
    final accent = _readinessAccent(readiness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your Results',
          style: AppTheme.headingLarge.copyWith(
            color: Colors.white.withOpacity(0.95),
            fontSize: 38,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        ShaderMask(
          shaderCallback: (rect) => LinearGradient(
            colors: accent,
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ).createShader(rect),
          blendMode: BlendMode.srcIn,
          child: Text(
            subtitle,
            style: AppTheme.headingMedium.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (readiness.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          _pill(label: 'Readiness', value: readiness, accent: accent),
        ],
      ],
    );
  }

  String _readinessSubtitle(String readiness) {
    final v = readiness.trim().toLowerCase();
    if (v.contains('not ready')) return 'Concerning Patterns';
    if (v.contains('develop')) return 'Developing Patterns';
    if (v == 'ready') return 'Strong Readiness';
    if (v.isEmpty) return 'Your Assessment';
    return readiness;
  }

  List<Color> _readinessAccent(String readiness) {
    final v = readiness.trim().toLowerCase();
    if (v.contains('not ready')) {
      return const [Color(0xFFFF6AAE), Color(0xFFB06CFF)];
    }
    if (v.contains('develop')) {
      return const [Color(0xFF54F0FF), Color(0xFF4C8DFF)];
    }
    if (v == 'ready') {
      return const [Color(0xFF6CFFB0), Color(0xFF54F0FF)];
    }
    return const [Color(0xFFB06CFF), Color(0xFF54F0FF)];
  }

  Widget _sectionCard({
    required String title,
    required String iconAsset,
    required List<Color> accent,
    required Widget child,
    Color? headerGlowColor,
  }) {
    final glow = headerGlowColor ?? accent.last;
    return _cosmicCard(
      accent: accent,
      starsSeed: _stableSeed(title),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _svgNeonIcon(
                asset: iconAsset,
                size: 30,
                tint: Colors.white,
                opacity: 0.95,
                glowColor: glow,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withOpacity(0.92),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  glow.withOpacity(0.75),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _bullets({
    required List<dynamic> items,
    required String bulletAsset,
    required Color bulletColor,
    String Function(String text)? iconForItem,
    bool tintIcons = true,
    double iconOpacity = 0.55,
    double iconSize = 20,
    bool glow = false,
  }) {
    return Column(
      children: items
          .map(
            (it) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: _svgNeonIcon(
                      asset: iconForItem?.call(it.toString()) ?? bulletAsset,
                      size: iconSize,
                      opacity: iconOpacity,
                      tint: tintIcons ? bulletColor : Colors.white,
                      glowColor: glow ? bulletColor : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      it.toString(),
                      style: AppTheme.bodyLarge.copyWith(
                        color: Colors.white.withOpacity(0.84),
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  String _concernIconFor(String text) {
    final t = text.toLowerCase();
    if (t.contains('overextend') ||
        t.contains('over-extend') ||
        t.contains('overextend') ||
        t.contains('burnout') ||
        t.contains('crisis') ||
        t.contains('immediate') ||
        t.contains('immediately') ||
        t.contains('overwhelm')) {
      return 'assets/icons/results/swirl.svg';
    }
    if (t.contains('meeting') ||
        t.contains('attendance') ||
        t.contains('regular') ||
        t.contains('meetings')) {
      return 'assets/icons/results/calendar.svg';
    }
    if (t.contains('boundary') ||
        t.contains('boundaries') ||
        t.contains('relationship') ||
        t.contains('relationships') ||
        t.contains('avoidant') ||
        t.contains('codepend') ||
        t.contains('tendenc')) {
      return 'assets/icons/results/link.svg';
    }
    if (t.contains('feedback') ||
        t.contains('self-perception') ||
        t.contains('self perception') ||
        t.contains('external') ||
        t.contains('blind spot') ||
        t.contains('overreliance')) {
      return 'assets/icons/results/question_head.svg';
    }
    return 'assets/icons/results/concerns.svg';
  }

  String _strengthIconFor(String text) {
    final t = text.toLowerCase();
    if (t.contains('humility') ||
        t.contains('open') ||
        t.contains('openness') ||
        t.contains('feedback')) {
      return 'assets/icons/results/sparkles.svg';
    }
    if (t.contains('boundary') ||
        t.contains('boundaries') ||
        t.contains('capacity')) {
      return 'assets/icons/results/shield.svg';
    }
    if (t.contains('collaborative') ||
        t.contains('autonomy') ||
        t.contains('style') ||
        t.contains('respect')) {
      return 'assets/icons/results/people.svg';
    }
    if (t.contains('recovery') ||
        t.contains('program') ||
        t.contains('meetings') ||
        t.contains('engaged') ||
        t.contains('active') ||
        t.contains('strengthen')) {
      return 'assets/icons/results/rocket.svg';
    }
    if (t.contains('growth') || t.contains('learn') || t.contains('improve')) {
      return 'assets/icons/results/sparkles.svg';
    }
    return 'assets/icons/results/strengths.svg';
  }

  String _growthIconFor(String text) {
    final t = text.toLowerCase();
    if (t.contains('self-care') ||
        t.contains('self care') ||
        t.contains('healthier') ||
        t.contains('overextend') ||
        t.contains('boundar')) {
      // Matches the "squiggle" style seen in the reference mock.
      return 'assets/icons/results/swirl.svg';
    }
    if (t.contains('ego') || t.contains('validation')) {
      return 'assets/icons/results/question_head.svg';
    }
    if (t.contains('burnout') ||
        t.contains('overextension') ||
        t.contains('capacity') ||
        t.contains('limits')) {
      return 'assets/icons/results/gauge.svg';
    }
    if (t.contains('relationship') ||
        t.contains('relationships') ||
        t.contains('codepend') ||
        t.contains('roles')) {
      return 'assets/icons/results/link.svg';
    }
    if (t.contains('emotional') ||
        t.contains('maturity') ||
        t.contains('trigger') ||
        t.contains('triggers')) {
      return 'assets/icons/results/growth.svg';
    }
    if (t.contains('flex') ||
        t.contains('collaboration') ||
        t.contains('control') ||
        t.contains('rigid')) {
      return 'assets/icons/results/people.svg';
    }
    if (t.contains('consisten') ||
        t.contains('communication') ||
        t.contains('structure')) {
      return 'assets/icons/results/calendar.svg';
    }
    return 'assets/icons/results/growth.svg';
  }

  Widget _metricCard({
    required String label,
    required String value,
    required List<Color> accent,
  }) {
    return _cosmicCard(
      accent: accent,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTheme.caption.copyWith(
              color: Colors.white.withOpacity(0.70),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ShaderMask(
            shaderCallback: (rect) => LinearGradient(
              colors: accent,
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ).createShader(rect),
            blendMode: BlendMode.srcIn,
            child: Text(
              value,
              style: AppTheme.headingMedium.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill({
    required String label,
    required String value,
    required List<Color> accent,
  }) {
    return _cosmicCard(
      accent: accent,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      borderRadius: 18,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: AppTheme.caption.copyWith(
              color: Colors.white.withOpacity(0.70),
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            value,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white.withOpacity(0.88),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniCard({
    required List<Color> accent,
    required String iconAsset,
    required String text,
  }) {
    return _cosmicCard(
      accent: accent,
      starsSeed: _stableSeed(text),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      borderRadius: 18,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _svgNeonIcon(asset: iconAsset, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTheme.bodyLarge.copyWith(
                color: Colors.white.withOpacity(0.86),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _gradientButton({
    required String label,
    required VoidCallback onPressed,
    required List<Color> colors,
  }) {
    final radius = BorderRadius.circular(18);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: radius,
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: colors.last.withOpacity(0.35),
                blurRadius: 24,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Center(
            child: Text(
              label,
              style: AppTheme.bodyLarge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _svgNeonIcon({
    required String asset,
    required double size,
    Color? tint,
    double opacity = 1,
    Color? glowColor,
  }) {
    final main = SvgPicture.asset(
      asset,
      fit: BoxFit.contain,
      colorFilter: tint == null
          ? null
          : ColorFilter.mode(tint, BlendMode.srcIn),
    );

    return SizedBox(
      width: size,
      height: size,
      child: Opacity(
        opacity: opacity,
        child: glowColor == null
            ? main
            : Stack(
                alignment: Alignment.center,
                children: [
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: Opacity(
                      opacity: 0.70,
                      child: SvgPicture.asset(
                        asset,
                        fit: BoxFit.contain,
                        colorFilter: ColorFilter.mode(
                          glowColor,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                  main,
                ],
              ),
      ),
    );
  }

  Widget _cosmicCard({
    required List<Color> accent,
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(16),
    double borderRadius = 22,
    int? starsSeed,
  }) {
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          colors: [
            accent.first.withOpacity(0.70),
            accent.last.withOpacity(0.70),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.first.withOpacity(0.22),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.55),
            blurRadius: 40,
            offset: const Offset(0, 22),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.3),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white.withOpacity(0.08)),
                borderRadius: radius,
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withOpacity(0.24),
                            Colors.black.withOpacity(0.12),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                  if (starsSeed != null)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: radius,
                        child: CustomPaint(
                          painter: _CosmicDustPainter(
                            seed: starsSeed,
                            tint: accent.last.withOpacity(0.22),
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        gradient: LinearGradient(
                          colors: [
                            accent.first.withOpacity(0.12),
                            accent.last.withOpacity(0.10),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withOpacity(0.12),
                            Colors.white.withOpacity(0.03),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                  Padding(padding: padding, child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  int _stableSeed(String input) {
    var hash = 2166136261;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash;
  }
}

class AppColors {
  static const bg = Color(0xFF070A1A);
  static const purple = Color(0xFF8B5CF6);
  static const indigo = Color(0xFF6366F1);
  static const cyan = Color(0xFF22D3EE);
  static const text = Colors.white;
  static const textDim = Color(0xB3FFFFFF);
  static const borderDim = Color(0x26FFFFFF);
}

class GlowProgressBar extends StatelessWidget {
  final double value;
  const GlowProgressBar({super.key, required this.value});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 6,
        color: Colors.white.withOpacity(0.08),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.purple, AppColors.indigo, AppColors.cyan],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.cyan.withOpacity(0.25),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CategoryPill extends StatelessWidget {
  final IconData icon;
  final String text;
  const CategoryPill({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: const LinearGradient(
          colors: [Color(0xFFB987FF), Color(0xFF8E79D9)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD079FF).withOpacity(0.26),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.1),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: const Color(0xFF2A1A57).withOpacity(0.88),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0xFFF093FF), Color(0xFF8D5BFF)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE786FF).withOpacity(0.38),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: Icon(icon, size: 12, color: Colors.white),
              ),
              const SizedBox(width: 6),
              Text(
                text,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.95),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AnswerOption {
  final String text;
  final IconData icon;
  final Color accent;
  const AnswerOption({
    required this.text,
    required this.icon,
    required this.accent,
  });
}

class _OptionStyle {
  final IconData icon;
  final Color accent;
  const _OptionStyle(this.icon, this.accent);
}

class _AssessmentOption {
  final String id;
  final AnswerOption option;
  const _AssessmentOption({required this.id, required this.option});
}

class GradientBorderCard extends StatelessWidget {
  final Widget child;
  final bool selected;

  const GradientBorderCard({
    super.key,
    required this.child,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    const borderGradient = LinearGradient(
      colors: [Color(0xFF8B5CF6), Color(0xFF6366F1), Color(0xFF22D3EE)],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    );
    final unselectedBorder = Colors.white.withOpacity(0.10);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: selected ? borderGradient : null,
        color: selected ? null : Colors.white.withOpacity(0.05),
        boxShadow: [
          if (selected) ...[
            BoxShadow(
              color: const Color(0xFF22D3EE).withOpacity(0.18),
              blurRadius: 30,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: const Color(0xFF8B5CF6).withOpacity(0.14),
              blurRadius: 26,
              spreadRadius: 1,
            ),
          ] else ...[
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ],
      ),
      padding: const EdgeInsets.all(1.2),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: selected ? Colors.transparent : unselectedBorder,
                width: 1,
              ),
              color: const Color(0xFF0B0F2A).withOpacity(0.55),
              gradient: LinearGradient(
                colors: selected
                    ? [
                        const Color(0xFF8B5CF6).withOpacity(0.16),
                        const Color(0xFF22D3EE).withOpacity(0.10),
                        Colors.white.withOpacity(0.03),
                      ]
                    : [
                        Colors.white.withOpacity(0.06),
                        Colors.white.withOpacity(0.03),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class AnswerCard extends StatelessWidget {
  final AnswerOption option;
  final bool selected;
  final VoidCallback onTap;

  const AnswerCard({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final parts = option.text.split(' - ');
    final title = parts.first;
    final subtitle = parts.length > 1 ? parts.skip(1).join(' - ') : null;

    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GradientBorderCard(
          selected: selected,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _GlowIcon(
                  icon: option.icon,
                  accent: option.accent,
                  selected: selected,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: subtitle == null
                      ? Text(
                          title,
                          style: TextStyle(
                            color: selected
                                ? Colors.white
                                : Colors.white.withOpacity(0.86),
                            fontSize: 14.5,
                            height: 1.25,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : Colors.white.withOpacity(0.86),
                                fontSize: 14.5,
                                height: 1.2,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: TextStyle(
                                color: Colors.white.withOpacity(
                                  selected ? 0.84 : 0.72,
                                ),
                                fontSize: 12.5,
                                height: 1.25,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(width: 8),
                _RadioDot(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowIcon extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final bool selected;

  const _GlowIcon({
    required this.icon,
    required this.accent,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    const innerGradient = LinearGradient(
      colors: [Color(0xFF8B5CF6), Color(0xFF22D3EE)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: selected ? innerGradient : null,
        color: selected ? null : Colors.white.withOpacity(0.08),
        boxShadow: [
          BoxShadow(
            color: (selected ? const Color(0xFF22D3EE) : accent).withOpacity(
              selected ? 0.22 : 0.10,
            ),
            blurRadius: selected ? 22 : 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF0B0F2A).withOpacity(0.55),
          ),
          child: Icon(
            icon,
            size: 17,
            color: Colors.white.withOpacity(selected ? 1.0 : 0.80),
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  final bool selected;
  const _RadioDot({required this.selected});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color:
                      (selected
                              ? const Color(0xFF6EE9FF)
                              : const Color(0xFFC7AAFF))
                          .withOpacity(selected ? 0.24 : 0.12),
                  blurRadius: selected ? 10 : 6,
                ),
              ],
              border: Border.all(
                color: selected
                    ? const Color(0xFF8B5CF6).withOpacity(0.72)
                    : Colors.white.withOpacity(0.34),
                width: selected ? 1.4 : 1.0,
              ),
              color: const Color(0xFF261F50).withOpacity(0.65),
            ),
          ),
          Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF101530).withOpacity(0.9),
            ),
          ),
          if (selected)
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFFE8C8FF), Color(0xFF78CCFF)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class GlassButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  const GlassButton({
    super.key,
    required this.label,
    this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final radius = BorderRadius.circular(14);
    final buttonBody = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: primary && enabled
            ? const LinearGradient(
                colors: [AppColors.purple, AppColors.indigo, AppColors.cyan],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              )
            : null,
        color: (!primary || !enabled) ? Colors.white.withOpacity(0.08) : null,
        border: Border.all(
          color: enabled
              ? Colors.white.withOpacity(0.12)
              : Colors.white.withOpacity(0.06),
        ),
        boxShadow: primary && enabled
            ? [
                BoxShadow(
                  color: AppColors.cyan.withOpacity(0.20),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
              ]
            : [],
      ),
      child: Text(
        label,
        style: TextStyle(
          color: enabled ? Colors.white : Colors.white.withOpacity(0.35),
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    );
    final child = primary
        ? buttonBody
        : ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: buttonBody,
            ),
          );

    return GestureDetector(onTap: onTap, child: child);
  }
}

class PremiumBackground extends StatelessWidget {
  final Widget child;
  const PremiumBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: Image(
            image: AssetImage('assets/images/HD_Background.jpg'),
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
        ),
        Positioned.fill(
          child: Container(color: const Color(0xFF060719).withOpacity(0.42)),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF2A0E53).withOpacity(0.30),
                  const Color(0xFF130A33).withOpacity(0.25),
                  const Color(0xFF060719).withOpacity(0.34),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF9C5CFF).withOpacity(0.22),
                  Colors.transparent,
                ],
                radius: 0.95,
                center: const Alignment(0, -0.35),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF55D9FF).withOpacity(0.12),
                  Colors.transparent,
                ],
                radius: 0.85,
                center: const Alignment(0.7, 0.55),
              ),
            ),
          ),
        ),
        const Positioned.fill(child: IgnorePointer(child: _StarField())),
        child,
      ],
    );
  }
}

class _StarField extends StatelessWidget {
  const _StarField();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _StarPainter());
  }
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(3);
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < 170; i++) {
      final dx = random.nextDouble() * size.width;
      final dy = random.nextDouble() * size.height;
      final radius = (random.nextDouble() * 1.25) + 0.15;
      final alpha = (random.nextDouble() * 0.15) + 0.02;
      paint.color = Colors.white.withOpacity(alpha);
      canvas.drawCircle(Offset(dx, dy), radius, paint);
    }

    final glowPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFFA86EFF).withOpacity(0.12),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.38, size.height * 0.22),
              radius: size.shortestSide * 0.5,
            ),
          );
    canvas.drawRect(Offset.zero & size, glowPaint);

    final cyanPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFF63DFFF).withOpacity(0.10),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.68, size.height * 0.70),
              radius: size.shortestSide * 0.46,
            ),
          );
    canvas.drawRect(Offset.zero & size, cyanPaint);

    final streakPaint = Paint()
      ..color = const Color(0xFF83E7FF).withOpacity(0.05)
      ..strokeWidth = 1.0;
    for (int i = 0; i < 10; i++) {
      final y = random.nextDouble() * size.height;
      final x = random.nextDouble() * size.width;
      canvas.drawLine(Offset(x - 16, y), Offset(x + 16, y), streakPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CosmicDustPainter extends CustomPainter {
  final int seed;
  final Color tint;

  const _CosmicDustPainter({required this.seed, required this.tint});

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(seed);

    final dotPaint = Paint()..style = PaintingStyle.fill;
    final dotCount = (size.shortestSide * 1.15).clamp(70, 160).toInt();

    for (var i = 0; i < dotCount; i++) {
      final x = r.nextDouble() * size.width;
      final y = r.nextDouble() * size.height;
      final radius = (r.nextDouble() * 1.4) + 0.2;
      final alpha = (r.nextDouble() * 0.22) + 0.03;
      dotPaint.color = Colors.white.withOpacity(alpha);
      canvas.drawCircle(Offset(x, y), radius, dotPaint);
    }

    final blobPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 4; i++) {
      final x = r.nextDouble() * size.width;
      final y = r.nextDouble() * size.height;
      final w = (r.nextDouble() * 0.55 + 0.35) * size.width;
      final h = (r.nextDouble() * 0.55 + 0.35) * size.height;
      blobPaint.color = tint.withOpacity(0.20);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        blobPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CosmicDustPainter oldDelegate) {
    return oldDelegate.seed != seed || oldDelegate.tint != tint;
  }
}

class _FireworkBurst {
  final double x;
  final double y;
  final double start;
  final Color color;
  final int particles;

  const _FireworkBurst({
    required this.x,
    required this.y,
    required this.start,
    required this.color,
    required this.particles,
  });
}

class _FireworksPainter extends CustomPainter {
  final double progress;
  final List<_FireworkBurst> bursts;

  const _FireworksPainter({required this.progress, required this.bursts});

  @override
  void paint(Canvas canvas, Size size) {
    final dimPaint = Paint()..color = Colors.black.withValues(alpha: 0.22);
    canvas.drawRect(Offset.zero & size, dimPaint);

    final glowPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFFB07CFF).withValues(alpha: 0.16),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.48, size.height * 0.38),
              radius: size.shortestSide * 0.72,
            ),
          );
    canvas.drawRect(Offset.zero & size, glowPaint);

    for (var i = 0; i < bursts.length; i++) {
      _paintBurst(canvas, size, bursts[i], i);
    }
  }

  void _paintBurst(Canvas canvas, Size size, _FireworkBurst burst, int index) {
    final center = Offset(size.width * burst.x, size.height * burst.y);
    final launchWindow = 0.11;
    final burstWindow = 0.42;
    final start = burst.start;
    final end = start + burstWindow;

    if (progress >= start - launchWindow && progress < start) {
      final launchT = ((progress - (start - launchWindow)) / launchWindow)
          .clamp(0.0, 1.0);
      final rocketPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.65 - (launchT * 0.25))
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;

      final from = Offset(center.dx, size.height + 24);
      final to = Offset(
        center.dx + (sin(index * 2.1) * 14),
        center.dy + (1 - launchT) * 38,
      );
      canvas.drawLine(from, to, rocketPaint);
    }

    if (progress < start || progress > end) return;

    final t = ((progress - start) / burstWindow).clamp(0.0, 1.0);
    final fade = (1 - t).clamp(0.0, 1.0);
    final radius =
        lerpDouble(
          8,
          size.shortestSide * 0.23,
          Curves.easeOutCubic.transform(t),
        ) ??
        0;
    final rng = Random((index + 1) * 91);

    final ringPaint = Paint()
      ..color = burst.color.withValues(alpha: 0.28 * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(center, radius * 0.74, ringPaint);

    final outerRingPaint = Paint()
      ..color = burst.color.withValues(alpha: 0.14 * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(center, radius * 1.02, outerRingPaint);

    for (var i = 0; i < burst.particles; i++) {
      final theta = (2 * pi * i / burst.particles) + (index * 0.31);
      final jitter = (rng.nextDouble() - 0.5) * 0.18;
      final dx = cos(theta + jitter);
      final dy = sin(theta + jitter);
      final tailStart = center + Offset(dx * radius * 0.22, dy * radius * 0.22);
      final tailEnd = center + Offset(dx * radius, dy * radius);

      final streakPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.95 * fade),
            burst.color.withValues(alpha: 0.82 * fade),
            burst.color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromPoints(tailStart, tailEnd))
        ..strokeWidth = lerpDouble(2.7, 0.7, t) ?? 1.1
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(tailStart, tailEnd, streakPaint);

      final sparkPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.95 * fade)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        tailEnd,
        (lerpDouble(2.1, 0.45, t) ?? 0.9) * (0.9 + rng.nextDouble() * 0.35),
        sparkPaint,
      );
    }

    final corePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.95 * fade),
          burst.color.withValues(alpha: 0.8 * fade),
          burst.color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 0.34));
    canvas.drawCircle(center, radius * 0.34, corePaint);
  }

  @override
  bool shouldRepaint(covariant _FireworksPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.bursts != bursts;
  }
}

/* Legacy questions (email package v1.0.0, Feb 2026).
const _questions = <Map<String, dynamic>>[
  {'category': 'Motivation', 'question': 'When someone asks how many sponsees you have, how do you feel?', 'options': [{'id': 'a', 'text': "Proud—it shows I'm trusted in the community", 'flag': 'ego'}, {'id': 'b', 'text': "Uncomfortable—it's not about the number", 'flag': 'service'}, {'id': 'c', 'text': 'Motivated to take on more', 'flag': 'ego'}, {'id': 'd', 'text': 'Depends on how my sponsees are actually doing', 'flag': 'service'}]},
  {'category': 'Motivation', 'question': 'What drew you to consider becoming a sponsor?', 'options': [{'id': 'a', 'text': 'I want to give back what was given to me', 'flag': 'service'}, {'id': 'b', 'text': 'People respect sponsors in the community', 'flag': 'ego'}, {'id': 'c', 'text': 'My sponsor suggested I was ready', 'flag': 'neutral'}, {'id': 'd', 'text': 'It will strengthen my own recovery', 'flag': 'mixed'}]},
  {'category': 'Motivation', 'question': 'How do you feel when a sponsee succeeds in their recovery?', 'options': [{'id': 'a', 'text': 'Proud that I helped make it happen', 'flag': 'ego'}, {'id': 'b', 'text': 'Grateful they did the work themselves', 'flag': 'service'}, {'id': 'c', 'text': 'Validated in my ability to sponsor', 'flag': 'ego'}, {'id': 'd', 'text': "Happy for them, it's their journey", 'flag': 'service'}]},
  {'category': 'Motivation', 'question': 'When do you talk about your sponsees in meetings?', 'options': [{'id': 'a', 'text': "When their progress illustrates a point I'm making", 'flag': 'mixed'}, {'id': 'b', 'text': 'Rarely or never—their anonymity matters', 'flag': 'service'}, {'id': 'c', 'text': 'When others ask about my experience as a sponsor', 'flag': 'neutral'}, {'id': 'd', 'text': 'When it demonstrates my understanding of recovery', 'flag': 'ego'}]},
  {'category': 'Capacity', 'question': 'A struggling sponsee calls you at 2am. You have work at 6am. You:', 'options': [{'id': 'a', 'text': "Answer immediately—that's what sponsors do", 'flag': 'burnout'}, {'id': 'b', 'text': 'Text back "call someone else, I need sleep"', 'flag': 'boundary'}, {'id': 'c', 'text': 'Answer but keep it brief', 'flag': 'mixed'}, {'id': 'd', 'text': 'Depends on which sponsee and their situation', 'flag': 'favoritism'}]},
  {'category': 'Capacity', 'question': 'How many sponsees can you effectively support?', 'options': [{'id': 'a', 'text': 'As many as need help', 'flag': 'no_boundary'}, {'id': 'b', 'text': '2-3 maximum', 'flag': 'realistic'}, {'id': 'c', 'text': 'Depends on their needs', 'flag': 'rationalization'}, {'id': 'd', 'text': 'I currently have X and feel comfortable with that number', 'flag': 'realistic'}]},
  {'category': 'Capacity', 'question': "You're feeling overwhelmed with personal issues. A potential sponsee asks you to sponsor them. You:", 'options': [{'id': 'a', 'text': 'Say yes—helping others helps me too', 'flag': 'avoidance'}, {'id': 'b', 'text': "Decline and explain I'm not in a position to take on more", 'flag': 'boundary'}, {'id': 'c', 'text': 'Say yes but plan to set lighter expectations', 'flag': 'rationalization'}, {'id': 'd', 'text': 'Feel guilty but probably say yes anyway', 'flag': 'boundary_issue'}]},
  {'category': 'Capacity', 'question': 'How often do you cancel or reschedule sponsee meetings?', 'options': [{'id': 'a', 'text': "Almost never—they're my priority", 'flag': 'burnout'}, {'id': 'b', 'text': 'Occasionally when necessary', 'flag': 'realistic'}, {'id': 'c', 'text': "More often than I'd like—I'm overextended", 'flag': 'capacity_issue'}, {'id': 'd', 'text': "Rarely, but I don't feel guilty when I do", 'flag': 'realistic'}]},
  {'category': 'Authority', 'question': 'When a sponsee disagrees with your guidance, you:', 'options': [{'id': 'a', 'text': 'Stand firm—I have more experience', 'flag': 'authoritarian'}, {'id': 'b', 'text': 'Get curious about why they disagree', 'flag': 'collaborative'}, {'id': 'c', 'text': 'Feel disrespected', 'flag': 'ego'}, {'id': 'd', 'text': 'Suggest they find a different sponsor', 'flag': 'rigid'}]},
  {'category': 'Authority', 'question': "How do you handle giving a sponsee advice that they don't follow?", 'options': [{'id': 'a', 'text': "Frustrated—why ask if they won't listen?", 'flag': 'ego'}, {'id': 'b', 'text': "Accept it—they're autonomous", 'flag': 'collaborative'}, {'id': 'c', 'text': 'Concerned about the consequences for them', 'flag': 'service'}, {'id': 'd', 'text': 'Feel like I failed as their sponsor', 'flag': 'codependent'}]},
  {'category': 'Authority', 'question': 'A sponsee asks if they can work with another sponsor on a specific issue. You:', 'options': [{'id': 'a', 'text': 'Feel hurt—am I not enough?', 'flag': 'ego'}, {'id': 'b', 'text': 'Encourage it—specialized support is valuable', 'flag': 'collaborative'}, {'id': 'c', 'text': "Ask why I can't help with that issue", 'flag': 'insecure'}, {'id': 'd', 'text': 'Support it but feel a little uncomfortable', 'flag': 'mixed'}]},
  {'category': 'Authority', 'question': 'How do you view your role as a sponsor?', 'options': [{'id': 'a', 'text': "Guide who's walked the path before them", 'flag': 'service'}, {'id': 'b', 'text': 'Authority figure in their recovery', 'flag': 'authoritarian'}, {'id': 'c', 'text': 'Fellow traveler sharing experience', 'flag': 'collaborative'}, {'id': 'd', 'text': 'Teacher who knows what they need', 'flag': 'authoritarian'}]},
  {'category': 'Self-Awareness', 'question': 'How often do you still struggle with your own recovery?', 'options': [{'id': 'a', 'text': "Rarely—I've got this figured out", 'flag': 'overconfident'}, {'id': 'b', 'text': 'Daily—recovery is ongoing', 'flag': 'humble'}, {'id': 'c', 'text': 'Sometimes, but I handle it', 'flag': 'denial'}, {'id': 'd', 'text': "I don't struggle anymore", 'flag': 'dangerous'}]},
  {'category': 'Self-Awareness', 'question': 'When was the last time you admitted \"I don\\'t know\" to a sponsee?', 'options': [{'id': 'a', 'text': "Recently—there's always more to learn", 'flag': 'humble'}, {'id': 'b', 'text': "It's been a while—I usually have answers", 'flag': 'overconfident'}, {'id': 'c', 'text': 'I try to always have guidance to offer', 'flag': 'overconfident'}, {'id': 'd', 'text': "Often—I'm still figuring things out myself", 'flag': 'humble'}]},
  {'category': 'Self-Awareness', 'question': 'How do you handle feedback about your sponsorship style?', 'options': [{'id': 'a', 'text': 'Grateful—it helps me improve', 'flag': 'growth'}, {'id': 'b', 'text': 'Defensive—I know what works', 'flag': 'ego'}, {'id': 'c', 'text': 'Consider it but trust my approach', 'flag': 'mixed'}, {'id': 'd', 'text': "Depends who it's from", 'flag': 'selective'}]},
  {'category': 'Self-Awareness', 'question': 'What are your weaknesses as a sponsor?', 'options': [{'id': 'a', 'text': 'I can name several specific ones', 'flag': 'aware'}, {'id': 'b', 'text': 'Maybe being too available?', 'flag': 'humble_brag'}, {'id': 'c', 'text': "I'm still discovering them", 'flag': 'growth'}, {'id': 'd', 'text': 'Not sure—I focus on strengths', 'flag': 'avoidant'}]},
  {'category': 'Emotional Maturity', 'question': 'A sponsee relapses after months of sobriety. Your first reaction:', 'options': [{'id': 'a', 'text': 'What did I miss? What should I have done differently?', 'flag': 'codependent'}, {'id': 'b', 'text': 'Disappointed in them', 'flag': 'judgment'}, {'id': 'c', 'text': 'Compassion—relapse is part of many recovery journeys', 'flag': 'mature'}, {'id': 'd', 'text': \"Frustrated they didn't reach out sooner\", 'flag': 'control'}]},
  {'category': 'Emotional Maturity', 'question': 'How do you handle your own difficult emotions?', 'options': [{'id': 'a', 'text': 'Process them with my sponsor/therapist', 'flag': 'healthy'}, {'id': 'b', 'text': 'Focus on helping others instead', 'flag': 'avoidance'}, {'id': 'c', 'text': 'Push through—sponsors need to be strong', 'flag': 'suppression'}, {'id': 'd', 'text': 'Use program tools and healthy coping skills', 'flag': 'healthy'}]},
  {'category': 'Emotional Maturity', 'question': 'A sponsee shares something you strongly disagree with morally. You:', 'options': [{'id': 'a', 'text': 'Share my perspective—they need guidance', 'flag': 'judgment'}, {'id': 'b', 'text': 'Listen without imposing my values', 'flag': 'mature'}, {'id': 'c', 'text': 'Feel uncomfortable but try to stay neutral', 'flag': 'growth'}, {'id': 'd', 'text': \"Question if I'm the right sponsor for them\", 'flag': 'boundary'}]},
  {'category': 'Emotional Maturity', 'question': 'How do you respond when a sponsee triggers one of your own issues?', 'options': [{'id': 'a', 'text': 'Recognize it and process it separately', 'flag': 'aware'}, {'id': 'b', 'text': 'Push it aside—their needs come first', 'flag': 'suppression'}, {'id': 'c', 'text': \"Share my experience if it's relevant\", 'flag': 'mixed'}, {'id': 'd', 'text': \"It rarely happens—I've worked through my issues\", 'flag': 'denial'}]},
  {'category': 'Recovery Quality', 'question': 'How often do you attend meetings?', 'options': [{'id': 'a', 'text': '3+ times per week', 'flag': 'active'}, {'id': 'b', 'text': '1-2 times per week', 'flag': 'moderate'}, {'id': 'c', 'text': 'A few times per month', 'flag': 'minimal'}, {'id': 'd', 'text': 'Irregularly', 'flag': 'concerning'}]},
  {'category': 'Recovery Quality', 'question': 'Are you currently working with your own sponsor?', 'options': [{'id': 'a', 'text': 'Yes, actively and regularly', 'flag': 'active'}, {'id': 'b', 'text': 'Yes, but not very often', 'flag': 'minimal'}, {'id': 'c', 'text': 'No, but I have before', 'flag': 'concerning'}, {'id': 'd', 'text': \"No, I don't feel I need one anymore\", 'flag': 'dangerous'}]},
  {'category': 'Recovery Quality', 'question': 'When did you last do a thorough inventory (Step 4/10)?', 'options': [{'id': 'a', 'text': 'Within the past 6 months', 'flag': 'active'}, {'id': 'b', 'text': 'Within the past year', 'flag': 'moderate'}, {'id': 'c', 'text': 'Over a year ago', 'flag': 'concerning'}, {'id': 'd', 'text': 'Not since I completed my initial steps', 'flag': 'stagnant'}]},
  {'category': 'Recovery Quality', 'question': 'How comfortable are you with your own vulnerabilities?', 'options': [{'id': 'a', 'text': 'Very—I share them regularly in appropriate contexts', 'flag': 'healthy'}, {'id': 'b', 'text': \"Somewhat—I'm still working on this\", 'flag': 'growth'}, {'id': 'c', 'text': 'Not very—sponsors should project strength', 'flag': 'concerning'}, {'id': 'd', 'text': \"I don't have many vulnerabilities to share\", 'flag': 'denial'}]},
  {'category': 'Consistency', 'question': 'How would your current sponsor describe your recovery?', 'options': [{'id': 'a', 'text': 'Strong and stable', 'flag': 'check_confidence'}, {'id': 'b', 'text': 'Growing with areas to work on', 'flag': 'check_humble'}, {'id': 'c', 'text': 'Solid but could be more engaged', 'flag': 'check_honest'}, {'id': 'd', 'text': \"I'm not sure what they'd say\", 'flag': 'check_disconnect'}]},
  {'category': 'Consistency', 'question': 'If a close friend in recovery was honest, what would they say is your biggest blind spot?', 'options': [{'id': 'a', 'text': \"I can name it—I'm working on it\", 'flag': 'check_aware'}, {'id': 'b', 'text': \"I'd have to ask them\", 'flag': 'check_open'}, {'id': 'c', 'text': \"I don't think I have major blind spots\", 'flag': 'check_denial'}, {'id': 'd', 'text': 'Maybe taking on too much?', 'flag': 'check_humblebrag'}]},
  {'category': 'Relationships', 'question': 'How do you handle it when a sponsee wants to end the sponsorship relationship?', 'options': [{'id': 'a', 'text': 'Support their decision and wish them well', 'flag': 'healthy'}, {'id': 'b', 'text': 'Try to understand what went wrong', 'flag': 'reflection'}, {'id': 'c', 'text': 'Feel hurt and rejected', 'flag': 'codependent'}, {'id': 'd', 'text': 'Feel relieved they made the choice', 'flag': 'avoidant'}]},
  {'category': 'Relationships', 'question': 'Do you have friendships with your sponsees?', 'options': [{'id': 'a', 'text': \"Yes—we're friends who happen to have this relationship\", 'flag': 'boundary_blur'}, {'id': 'b', 'text': 'Friendly but maintain a boundary', 'flag': 'healthy'}, {'id': 'c', 'text': \"No—sponsors shouldn't be friends with sponsees\", 'flag': 'rigid'}, {'id': 'd', 'text': 'With some but not others', 'flag': 'mixed'}]},
  {'category': 'Relationships', 'question': 'How do you feel about sponsees who move faster or slower through the steps than you did?', 'options': [{'id': 'a', 'text': \"Everyone's pace is their own\", 'flag': 'flexible'}, {'id': 'b', 'text': 'Slower is fine, faster makes me nervous', 'flag': 'control'}, {'id': 'c', 'text': \"There's a right pace—not too fast, not too slow\", 'flag': 'rigid'}, {'id': 'd', 'text': 'I trust their process', 'flag': 'collaborative'}]},
  {'category': 'Integration', 'question': \"What's your honest motivation for taking this assessment?\", 'options': [{'id': 'a', 'text': 'Genuine curiosity about my readiness', 'flag': 'growth'}, {'id': 'b', 'text': 'Someone suggested I should', 'flag': 'external'}, {'id': 'c', 'text': \"Want confirmation I'm ready\", 'flag': 'validation'}, {'id': 'd', 'text': 'Identify areas I can improve', 'flag': 'growth'}]},
  {'category': 'Integration', 'question': 'If this assessment suggested you wait before sponsoring, would you:', 'options': [{'id': 'a', 'text': 'Take it seriously and work on those areas', 'flag': 'coachable'}, {'id': 'b', 'text': 'Be disappointed but probably proceed anyway', 'flag': 'resistant'}, {'id': 'c', 'text': 'Question the validity of the assessment', 'flag': 'defensive'}, {'id': 'd', 'text': 'Discuss it with my sponsor', 'flag': 'wise'}]},
];
*/

// Normalized questions (ASCII-only) used by the app.
const _questions = <Map<String, dynamic>>[
  {
    'category': 'Motivation',
    'question':
        'When someone asks how many sponsees you have, how do you feel?',
    'options': [
      {
        'id': 'a',
        'text': 'Proud - it shows I\'m trusted in the community',
        'flag': 'ego',
      },
      {
        'id': 'b',
        'text': 'Uncomfortable - it\'s not about the number',
        'flag': 'service',
      },
      {'id': 'c', 'text': 'Motivated to take on more', 'flag': 'ego'},
      {
        'id': 'd',
        'text': 'Depends on how my sponsees are actually doing',
        'flag': 'service',
      },
    ],
  },
  {
    'category': 'Motivation',
    'question': 'What drew you to consider becoming a sponsor?',
    'options': [
      {
        'id': 'a',
        'text': 'I want to give back what was given to me',
        'flag': 'service',
      },
      {
        'id': 'b',
        'text': 'People respect sponsors in the community',
        'flag': 'ego',
      },
      {
        'id': 'c',
        'text': 'My sponsor suggested I was ready',
        'flag': 'neutral',
      },
      {
        'id': 'd',
        'text': 'It will strengthen my own recovery',
        'flag': 'mixed',
      },
    ],
  },
  {
    'category': 'Motivation',
    'question': 'How do you feel when a sponsee succeeds in their recovery?',
    'options': [
      {'id': 'a', 'text': 'Proud that I helped make it happen', 'flag': 'ego'},
      {
        'id': 'b',
        'text': 'Grateful they did the work themselves',
        'flag': 'service',
      },
      {'id': 'c', 'text': 'Validated in my ability to sponsor', 'flag': 'ego'},
      {
        'id': 'd',
        'text': 'Happy for them, it\'s their journey',
        'flag': 'service',
      },
    ],
  },
  {
    'category': 'Motivation',
    'question': 'When do you talk about your sponsees in meetings?',
    'options': [
      {
        'id': 'a',
        'text': 'When their progress illustrates a point I\'m making',
        'flag': 'mixed',
      },
      {
        'id': 'b',
        'text': 'Rarely or never - their anonymity matters',
        'flag': 'service',
      },
      {
        'id': 'c',
        'text': 'When others ask about my experience as a sponsor',
        'flag': 'neutral',
      },
      {
        'id': 'd',
        'text': 'When it demonstrates my understanding of recovery',
        'flag': 'ego',
      },
    ],
  },
  {
    'category': 'Capacity',
    'question':
        'A struggling sponsee calls you at 2am. You have work at 6am. You:',
    'options': [
      {
        'id': 'a',
        'text': 'Answer immediately - that\'s what sponsors do',
        'flag': 'burnout',
      },
      {
        'id': 'b',
        'text': 'Text back \"call someone else, I need sleep\"',
        'flag': 'boundary',
      },
      {'id': 'c', 'text': 'Answer but keep it brief', 'flag': 'mixed'},
      {
        'id': 'd',
        'text': 'Depends on which sponsee and their situation',
        'flag': 'favoritism',
      },
    ],
  },
  {
    'category': 'Capacity',
    'question': 'How many sponsees can you effectively support?',
    'options': [
      {'id': 'a', 'text': 'As many as need help', 'flag': 'no_boundary'},
      {'id': 'b', 'text': '2-3 maximum', 'flag': 'realistic'},
      {'id': 'c', 'text': 'Depends on their needs', 'flag': 'rationalization'},
      {
        'id': 'd',
        'text': 'I currently have X and feel comfortable with that number',
        'flag': 'realistic',
      },
    ],
  },
  {
    'category': 'Capacity',
    'question':
        'You\'re feeling overwhelmed with personal issues. A potential sponsee asks you to sponsor them. You:',
    'options': [
      {
        'id': 'a',
        'text': 'Say yes - helping others helps me too',
        'flag': 'avoidance',
      },
      {
        'id': 'b',
        'text': 'Decline and explain I\'m not in a position to take on more',
        'flag': 'boundary',
      },
      {
        'id': 'c',
        'text': 'Say yes but plan to set lighter expectations',
        'flag': 'rationalization',
      },
      {
        'id': 'd',
        'text': 'Feel guilty but probably say yes anyway',
        'flag': 'boundary_issue',
      },
    ],
  },
  {
    'category': 'Capacity',
    'question': 'How often do you cancel or reschedule sponsee meetings?',
    'options': [
      {
        'id': 'a',
        'text': 'Almost never - they\'re my priority',
        'flag': 'burnout',
      },
      {'id': 'b', 'text': 'Occasionally when necessary', 'flag': 'realistic'},
      {
        'id': 'c',
        'text': 'More often than I\'d like - I\'m overextended',
        'flag': 'capacity_issue',
      },
      {
        'id': 'd',
        'text': 'Rarely, but I don\'t feel guilty when I do',
        'flag': 'realistic',
      },
    ],
  },
  {
    'category': 'Authority',
    'question': 'When a sponsee disagrees with your guidance, you:',
    'options': [
      {
        'id': 'a',
        'text': 'Stand firm - I have more experience',
        'flag': 'authoritarian',
      },
      {
        'id': 'b',
        'text': 'Get curious about why they disagree',
        'flag': 'collaborative',
      },
      {'id': 'c', 'text': 'Feel disrespected', 'flag': 'ego'},
      {
        'id': 'd',
        'text': 'Suggest they find a different sponsor',
        'flag': 'rigid',
      },
    ],
  },
  {
    'category': 'Authority',
    'question':
        'How do you handle giving a sponsee advice that they don\'t follow?',
    'options': [
      {
        'id': 'a',
        'text': 'Frustrated - why ask if they won\'t listen?',
        'flag': 'ego',
      },
      {
        'id': 'b',
        'text': 'Accept it - they\'re autonomous',
        'flag': 'collaborative',
      },
      {
        'id': 'c',
        'text': 'Concerned about the consequences for them',
        'flag': 'service',
      },
      {
        'id': 'd',
        'text': 'Feel like I failed as their sponsor',
        'flag': 'codependent',
      },
    ],
  },
  {
    'category': 'Authority',
    'question':
        'A sponsee asks if they can work with another sponsor on a specific issue. You:',
    'options': [
      {'id': 'a', 'text': 'Feel hurt - am I not enough?', 'flag': 'ego'},
      {
        'id': 'b',
        'text': 'Encourage it - specialized support is valuable',
        'flag': 'collaborative',
      },
      {
        'id': 'c',
        'text': 'Ask why I can\'t help with that issue',
        'flag': 'insecure',
      },
      {
        'id': 'd',
        'text': 'Support it but feel a little uncomfortable',
        'flag': 'mixed',
      },
    ],
  },
  {
    'category': 'Authority',
    'question': 'How do you view your role as a sponsor?',
    'options': [
      {
        'id': 'a',
        'text': 'Guide who\'s walked the path before them',
        'flag': 'service',
      },
      {
        'id': 'b',
        'text': 'Authority figure in their recovery',
        'flag': 'authoritarian',
      },
      {
        'id': 'c',
        'text': 'Fellow traveler sharing experience',
        'flag': 'collaborative',
      },
      {
        'id': 'd',
        'text': 'Teacher who knows what they need',
        'flag': 'authoritarian',
      },
    ],
  },
  {
    'category': 'Self-Awareness',
    'question': 'How often do you still struggle with your own recovery?',
    'options': [
      {
        'id': 'a',
        'text': 'Rarely - I\'ve got this figured out',
        'flag': 'overconfident',
      },
      {'id': 'b', 'text': 'Daily - recovery is ongoing', 'flag': 'humble'},
      {'id': 'c', 'text': 'Sometimes, but I handle it', 'flag': 'denial'},
      {'id': 'd', 'text': 'I don\'t struggle anymore', 'flag': 'dangerous'},
    ],
  },
  {
    'category': 'Self-Awareness',
    'question':
        'When was the last time you admitted \"I don\'t know\" to a sponsee?',
    'options': [
      {
        'id': 'a',
        'text': 'Recently - there\'s always more to learn',
        'flag': 'humble',
      },
      {
        'id': 'b',
        'text': 'It\'s been a while - I usually have answers',
        'flag': 'overconfident',
      },
      {
        'id': 'c',
        'text': 'I try to always have guidance to offer',
        'flag': 'overconfident',
      },
      {
        'id': 'd',
        'text': 'Often - I\'m still figuring things out myself',
        'flag': 'humble',
      },
    ],
  },
  {
    'category': 'Self-Awareness',
    'question': 'How do you handle feedback about your sponsorship style?',
    'options': [
      {'id': 'a', 'text': 'Grateful - it helps me improve', 'flag': 'growth'},
      {'id': 'b', 'text': 'Defensive - I know what works', 'flag': 'ego'},
      {'id': 'c', 'text': 'Consider it but trust my approach', 'flag': 'mixed'},
      {'id': 'd', 'text': 'Depends who it\'s from', 'flag': 'selective'},
    ],
  },
  {
    'category': 'Self-Awareness',
    'question': 'What are your weaknesses as a sponsor?',
    'options': [
      {'id': 'a', 'text': 'I can name several specific ones', 'flag': 'aware'},
      {'id': 'b', 'text': 'Maybe being too available?', 'flag': 'humble_brag'},
      {'id': 'c', 'text': 'I\'m still discovering them', 'flag': 'growth'},
      {
        'id': 'd',
        'text': 'Not sure - I focus on strengths',
        'flag': 'avoidant',
      },
    ],
  },
  {
    'category': 'Emotional Maturity',
    'question':
        'A sponsee relapses after months of sobriety. Your first reaction:',
    'options': [
      {
        'id': 'a',
        'text': 'What did I miss? What should I have done differently?',
        'flag': 'codependent',
      },
      {'id': 'b', 'text': 'Disappointed in them', 'flag': 'judgment'},
      {
        'id': 'c',
        'text': 'Compassion - relapse is part of many recovery journeys',
        'flag': 'mature',
      },
      {
        'id': 'd',
        'text': 'Frustrated they didn\'t reach out sooner',
        'flag': 'control',
      },
    ],
  },
  {
    'category': 'Emotional Maturity',
    'question': 'How do you handle your own difficult emotions?',
    'options': [
      {
        'id': 'a',
        'text': 'Process them with my sponsor/therapist',
        'flag': 'healthy',
      },
      {
        'id': 'b',
        'text': 'Focus on helping others instead',
        'flag': 'avoidance',
      },
      {
        'id': 'c',
        'text': 'Push through - sponsors need to be strong',
        'flag': 'suppression',
      },
      {
        'id': 'd',
        'text': 'Use program tools and healthy coping skills',
        'flag': 'healthy',
      },
    ],
  },
  {
    'category': 'Emotional Maturity',
    'question':
        'A sponsee shares something you strongly disagree with morally. You:',
    'options': [
      {
        'id': 'a',
        'text': 'Share my perspective - they need guidance',
        'flag': 'judgment',
      },
      {
        'id': 'b',
        'text': 'Listen without imposing my values',
        'flag': 'mature',
      },
      {
        'id': 'c',
        'text': 'Feel uncomfortable but try to stay neutral',
        'flag': 'growth',
      },
      {
        'id': 'd',
        'text': 'Question if I\'m the right sponsor for them',
        'flag': 'boundary',
      },
    ],
  },
  {
    'category': 'Emotional Maturity',
    'question':
        'How do you respond when a sponsee triggers one of your own issues?',
    'options': [
      {
        'id': 'a',
        'text': 'Recognize it and process it separately',
        'flag': 'aware',
      },
      {
        'id': 'b',
        'text': 'Push it aside - their needs come first',
        'flag': 'suppression',
      },
      {
        'id': 'c',
        'text': 'Share my experience if it\'s relevant',
        'flag': 'mixed',
      },
      {
        'id': 'd',
        'text': 'It rarely happens - I\'ve worked through my issues',
        'flag': 'denial',
      },
    ],
  },
  {
    'category': 'Recovery Quality',
    'question': 'How often do you attend meetings?',
    'options': [
      {'id': 'a', 'text': '3+ times per week', 'flag': 'active'},
      {'id': 'b', 'text': '1-2 times per week', 'flag': 'moderate'},
      {'id': 'c', 'text': 'A few times per month', 'flag': 'minimal'},
      {'id': 'd', 'text': 'Irregularly', 'flag': 'concerning'},
    ],
  },
  {
    'category': 'Recovery Quality',
    'question': 'Are you currently working with your own sponsor?',
    'options': [
      {'id': 'a', 'text': 'Yes, actively and regularly', 'flag': 'active'},
      {'id': 'b', 'text': 'Yes, but not very often', 'flag': 'minimal'},
      {'id': 'c', 'text': 'No, but I have before', 'flag': 'concerning'},
      {
        'id': 'd',
        'text': 'No, I don\'t feel I need one anymore',
        'flag': 'dangerous',
      },
    ],
  },
  {
    'category': 'Recovery Quality',
    'question': 'When did you last do a thorough inventory (Step 4/10)?',
    'options': [
      {'id': 'a', 'text': 'Within the past 6 months', 'flag': 'active'},
      {'id': 'b', 'text': 'Within the past year', 'flag': 'moderate'},
      {'id': 'c', 'text': 'Over a year ago', 'flag': 'concerning'},
      {
        'id': 'd',
        'text': 'Not since I completed my initial steps',
        'flag': 'stagnant',
      },
    ],
  },
  {
    'category': 'Recovery Quality',
    'question': 'How comfortable are you with your own vulnerabilities?',
    'options': [
      {
        'id': 'a',
        'text': 'Very - I share them regularly in appropriate contexts',
        'flag': 'healthy',
      },
      {
        'id': 'b',
        'text': 'Somewhat - I\'m still working on this',
        'flag': 'growth',
      },
      {
        'id': 'c',
        'text': 'Not very - sponsors should project strength',
        'flag': 'concerning',
      },
      {
        'id': 'd',
        'text': 'I don\'t have many vulnerabilities to share',
        'flag': 'denial',
      },
    ],
  },
  {
    'category': 'Consistency',
    'question': 'How would your current sponsor describe your recovery?',
    'options': [
      {'id': 'a', 'text': 'Strong and stable', 'flag': 'check_confidence'},
      {
        'id': 'b',
        'text': 'Growing with areas to work on',
        'flag': 'check_humble',
      },
      {
        'id': 'c',
        'text': 'Solid but could be more engaged',
        'flag': 'check_honest',
      },
      {
        'id': 'd',
        'text': 'I\'m not sure what they\'d say',
        'flag': 'check_disconnect',
      },
    ],
  },
  {
    'category': 'Consistency',
    'question':
        'If a close friend in recovery was honest, what would they say is your biggest blind spot?',
    'options': [
      {
        'id': 'a',
        'text': 'I can name it - I\'m working on it',
        'flag': 'check_aware',
      },
      {'id': 'b', 'text': 'I\'d have to ask them', 'flag': 'check_open'},
      {
        'id': 'c',
        'text': 'I don\'t think I have major blind spots',
        'flag': 'check_denial',
      },
      {
        'id': 'd',
        'text': 'Maybe taking on too much?',
        'flag': 'check_humblebrag',
      },
    ],
  },
  {
    'category': 'Relationships',
    'question':
        'How do you handle it when a sponsee wants to end the sponsorship relationship?',
    'options': [
      {
        'id': 'a',
        'text': 'Support their decision and wish them well',
        'flag': 'healthy',
      },
      {
        'id': 'b',
        'text': 'Try to understand what went wrong',
        'flag': 'reflection',
      },
      {'id': 'c', 'text': 'Feel hurt and rejected', 'flag': 'codependent'},
      {
        'id': 'd',
        'text': 'Feel relieved they made the choice',
        'flag': 'avoidant',
      },
    ],
  },
  {
    'category': 'Relationships',
    'question': 'Do you have friendships with your sponsees?',
    'options': [
      {
        'id': 'a',
        'text': 'Yes - we\'re friends who happen to have this relationship',
        'flag': 'boundary_blur',
      },
      {
        'id': 'b',
        'text': 'Friendly but maintain a boundary',
        'flag': 'healthy',
      },
      {
        'id': 'c',
        'text': 'No - sponsors shouldn\'t be friends with sponsees',
        'flag': 'rigid',
      },
      {'id': 'd', 'text': 'With some but not others', 'flag': 'mixed'},
    ],
  },
  {
    'category': 'Relationships',
    'question':
        'How do you feel about sponsees who move faster or slower through the steps than you did?',
    'options': [
      {'id': 'a', 'text': 'Everyone\'s pace is their own', 'flag': 'flexible'},
      {
        'id': 'b',
        'text': 'Slower is fine, faster makes me nervous',
        'flag': 'control',
      },
      {
        'id': 'c',
        'text': 'There\'s a right pace - not too fast, not too slow',
        'flag': 'rigid',
      },
      {'id': 'd', 'text': 'I trust their process', 'flag': 'collaborative'},
    ],
  },
  {
    'category': 'Integration',
    'question': 'What\'s your honest motivation for taking this assessment?',
    'options': [
      {
        'id': 'a',
        'text': 'Genuine curiosity about my readiness',
        'flag': 'growth',
      },
      {'id': 'b', 'text': 'Someone suggested I should', 'flag': 'external'},
      {'id': 'c', 'text': 'Want confirmation I\'m ready', 'flag': 'validation'},
      {'id': 'd', 'text': 'Identify areas I can improve', 'flag': 'growth'},
    ],
  },
  {
    'category': 'Integration',
    'question':
        'If this assessment suggested you wait before sponsoring, would you:',
    'options': [
      {
        'id': 'a',
        'text': 'Take it seriously and work on those areas',
        'flag': 'coachable',
      },
      {
        'id': 'b',
        'text': 'Be disappointed but probably proceed anyway',
        'flag': 'resistant',
      },
      {
        'id': 'c',
        'text': 'Question the validity of the assessment',
        'flag': 'defensive',
      },
      {'id': 'd', 'text': 'Discuss it with my sponsor', 'flag': 'wise'},
    ],
  },
];
