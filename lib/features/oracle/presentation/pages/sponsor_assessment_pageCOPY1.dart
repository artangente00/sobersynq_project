import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_background.dart';

class SponsorAssessmentPage extends StatefulWidget {
  const SponsorAssessmentPage({super.key});

  @override
  State<SponsorAssessmentPage> createState() => _SponsorAssessmentPageState();
}

class _SponsorAssessmentPageState extends State<SponsorAssessmentPage> {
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

    final severe = <String>{
      'dangerous',
      'no_boundary',
    };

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

    final boundarySignals = (flagCounts['boundary'] ?? 0) +
        (flagCounts['realistic'] ?? 0) +
        (flagCounts['healthy'] ?? 0);
    final egoSignals = (flagCounts['ego'] ?? 0) + (flagCounts['validation'] ?? 0);
    final burnoutSignals = (flagCounts['burnout'] ?? 0) +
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
      strengths.add('You demonstrate a collaborative, autonomy-respecting style.');
    }
    if ((flagCounts['active'] ?? 0) + (flagCounts['moderate'] ?? 0) >= 2) {
      strengths.add('Your recovery appears active and engaged.');
    }
    if (strengths.isEmpty) {
      strengths.add('You completed a thorough, honest self-check-in.');
    }

    final growthAreas = <String>[];
    if (egoSignals >= 2) {
      growthAreas.add('Reduce ego-driven sponsorship impulses; keep it about service.');
    }
    if (burnoutSignals >= 2) {
      growthAreas.add('Tighten capacity limits to prevent overextension and burnout.');
    }
    if ((flagCounts['codependent'] ?? 0) >= 1 ||
        (flagCounts['boundary_blur'] ?? 0) >= 1) {
      growthAreas.add('Clarify relationship boundaries to avoid codependency or blurred roles.');
    }
    if ((flagCounts['authoritarian'] ?? 0) >= 1 ||
        (flagCounts['rigid'] ?? 0) >= 2 ||
        (flagCounts['control'] ?? 0) >= 1) {
      growthAreas.add('Practice flexibility and collaboration over control or rigidity.');
    }
    if (growthAreas.isEmpty) {
      growthAreas.add('Continue strengthening consistency and communication.');
    }

    final concerns = <String>[];
    if (severeCount > 0) {
      concerns.add('One or more answers suggest high risk if you take on sponsees too soon.');
    }
    if ((flagCounts['dangerous'] ?? 0) > 0) {
      concerns.add('Consider re-engaging with your own sponsor before sponsoring others.');
    }
    if (concerns.isEmpty && readinessLevel != 'Ready') {
      concerns.add('Some areas look workable, but benefit from more stability first.');
    }

    final recommendations = <String>[];
    if (readinessLevel == 'Not Ready Yet') {
      recommendations.add('Pause sponsoring for now; focus on stabilizing your own program.');
      recommendations.add('Discuss these results with your sponsor and set a 30–60 day plan.');
      recommendations.add('Retake the assessment after consistent meeting + step work.');
    } else if (readinessLevel == 'Developing') {
      recommendations.add('Start with 1 sponsee (or co-sponsor) and set clear boundaries.');
      recommendations.add('Create a simple sponsorship structure (check-ins, meeting cadence, expectations).');
      recommendations.add('Retake in 30 days and adjust capacity based on reality.');
    } else {
      recommendations.add('Start small (1–2 sponsees) and review your capacity monthly.');
      recommendations.add('Keep anonymity, autonomy, and boundaries central.');
      recommendations.add('Retake in 60–90 days as your load changes.');
    }

    String suggestedSponseeLimit;
    if (readinessLevel == 'Not Ready Yet') {
      suggestedSponseeLimit = '0';
    } else if (readinessLevel == 'Developing') {
      suggestedSponseeLimit = boundarySignals >= 3 ? '1–2' : '1';
    } else {
      suggestedSponseeLimit = burnoutSignals >= 1 ? '1–2' : '2–3';
    }

    String retakeTimeline;
    if (readinessLevel == 'Not Ready Yet') {
      retakeTimeline = '4–8 weeks';
    } else if (readinessLevel == 'Developing') {
      retakeTimeline = '30 days';
    } else {
      retakeTimeline = '60–90 days';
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
              () => _result = _normalizeSponsorResult(decoded, rawBody: body)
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
    }
  }

  void _reset() {
    setState(() {
      _section = 'intro';
      _current = 0;
      _answers.clear();
      _result = null;
      _loading = false;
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
    final options = (q['options'] as List).cast<Map<String, dynamic>>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Sponsor Readiness'),
      ),
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Question ${_current + 1} of ${_questions.length}',
                          style: AppTheme.caption.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          '${(progress * 100).round()}% Complete',
                          style: AppTheme.caption.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white.withOpacity(0.08),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.buttonColor,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.08)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.buttonColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppTheme.buttonColor.withOpacity(0.3),
                            ),
                          ),
                          child: Text(
                            (q['category'] ?? '').toString(),
                            style: AppTheme.caption.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          (q['question'] ?? '').toString(),
                          style: AppTheme.headingMedium.copyWith(
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ...options.map((opt) {
                          final isSelected = selected == opt['id'];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => setState(
                                () => _answers[_current] = (opt['id'] ?? '')
                                    .toString(),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.buttonColor.withOpacity(0.35)
                                      : Colors.white.withOpacity(0.06),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppTheme.buttonColor
                                        : Colors.white.withOpacity(0.10),
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? AppTheme.textPrimary
                                              : Colors.white.withOpacity(0.25),
                                          width: 2,
                                        ),
                                        color: isSelected
                                            ? AppTheme.textPrimary
                                            : Colors.transparent,
                                      ),
                                      child: isSelected
                                          ? Center(
                                              child: Container(
                                                width: 10,
                                                height: 10,
                                                decoration: const BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: AppTheme.buttonColor,
                                                ),
                                              ),
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        (opt['text'] ?? '').toString(),
                                        style: AppTheme.bodyMedium.copyWith(
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _current == 0
                                    ? null
                                    : () => setState(() => _current--),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white.withOpacity(
                                    0.10,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text('Previous'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: selected == null
                                    ? null
                                    : () {
                                        if (_current == _questions.length - 1) {
                                          _analyze();
                                        } else {
                                          setState(() => _current++);
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.buttonColor,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  _current == _questions.length - 1
                                      ? 'Complete'
                                      : 'Next',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Results'),
      ),
      body: CustomBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Results',
                  style: AppTheme.headingLarge.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  readiness,
                  style: AppTheme.headingMedium.copyWith(
                    color: AppTheme.buttonColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _resultCard(title: 'Summary', content: summary),
                if (readiness.toLowerCase() == 'error') ...[
                  const SizedBox(height: 12),
                  _resultCard(
                    title: 'Debug (share with dev)',
                    content: [
                      if ((r['endpoint'] ?? '').toString().isNotEmpty)
                        'Endpoint: ${(r['endpoint'] ?? '').toString()}',
                      if (debug.isNotEmpty) debug,
                    ].join('\n'),
                  ),
                ],
                if (list('strengths').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _resultList(title: 'Strengths', items: list('strengths')),
                ],
                if (list('growthAreas').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _resultList(
                    title: 'Areas For Growth',
                    items: list('growthAreas'),
                  ),
                ],
                if (list('specificConcerns').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _resultList(
                    title: 'Specific Concerns',
                    items: list('specificConcerns'),
                  ),
                ],
                if (list('recommendations').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _resultList(
                    title: 'Recommendations',
                    items: list('recommendations'),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _metric(
                        label: 'Suggested Limit',
                        value: suggestedLimit,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _metric(label: 'Retake In', value: retake),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _reset,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.buttonColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Take Assessment Again',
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

  Widget _resultCard({required String title, required String content}) {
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
          Text(
            title,
            style: AppTheme.bodyLarge.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            content,
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _resultList({required String title, required List<dynamic> items}) {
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
          Text(
            title,
            style: AppTheme.bodyLarge.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ...items.map(
            (it) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: AppTheme.buttonColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      it.toString(),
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

  Widget _metric({required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTheme.headingMedium.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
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
