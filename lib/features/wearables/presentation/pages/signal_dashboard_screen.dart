import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/models/wearable_models.dart';
import '../controllers/wearables_controller.dart';

class SignalDashboardScreen extends StatelessWidget {
  const SignalDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<WearablesController>()
        ? Get.find<WearablesController>()
        : Get.put(WearablesController());

    return Scaffold(
      backgroundColor: AppTheme.midnight,
      appBar: AppBar(
        backgroundColor: AppTheme.midnight,
        title: const Text('Your Signals', style: AppTheme.headlineMedium),
        actions: [
          Obx(() => IconButton(
            icon: const Icon(Icons.sync_rounded, color: AppTheme.teal),
            onPressed: controller.isSyncing.value ? null : controller.sync,
          )),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.divider),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                // Risk score card
                Obx(() => _RiskScoreCard(score: controller.currentRiskScore.value))
                    .animate().fadeIn(duration: 500.ms),

                // 7-day chart
                Obx(() => controller.dailySummaries.isEmpty
                    ? const SizedBox.shrink()
                    : _SevenDayChart(summaries: controller.dailySummaries)
                        .animate(delay: 200.ms).fadeIn()),

                // Recent signals section header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Row(
                    children: [
                      Text('Recent Signals', style: AppTheme.headlineMedium),
                      const Spacer(),
                      Text('Last 7 days',
                          style: AppTheme.bodySmall
                              .copyWith(color: AppTheme.muted)),
                    ],
                  ),
                ).animate(delay: 300.ms).fadeIn(),
              ],
            ),
          ),

          // Signal events list
          Obx(() {
            final events = controller.recentSignals;
            if (events.isEmpty) {
              return SliverToBoxAdapter(
                child: _EmptySignals().animate(delay: 400.ms).fadeIn(),
              );
            }
            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _SignalEventTile(
                    event: events[i],
                  ).animate(delay: Duration(milliseconds: 400 + i * 40))
                      .fadeIn()
                      .slideX(begin: 0.05, end: 0),
                  childCount: events.length,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─── Risk Score Card ──────────────────────────────────────────────────────

class _RiskScoreCard extends StatelessWidget {
  final double score;
  const _RiskScoreCard({required this.score});

  Color get _color {
    if (score >= 6.0) return AppTheme.crisis;
    if (score >= 3.5) return AppTheme.warning;
    return AppTheme.teal;
  }

  String get _label {
    if (score >= 6.0) return 'Elevated Risk';
    if (score >= 3.5) return 'Moderate';
    return 'Looking Good';
  }

  String get _description {
    if (score >= 6.0) {
      return 'Your signals suggest elevated stress. Celion recommends checking in.';
    }
    if (score >= 3.5) {
      return 'A few signals are off from your baseline. Keep an eye on sleep and HRV.';
    }
    return 'Your biometric signals are within your normal range.';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _color.withOpacity(0.12),
              AppTheme.surface,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _color.withOpacity(0.3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Score ring
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 80,
                  height: 80,
                  child: CircularProgressIndicator(
                    value: score / 10.0,
                    backgroundColor: AppTheme.divider,
                    color: _color,
                    strokeWidth: 6,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      score.toStringAsFixed(1),
                      style: AppTheme.headlineLarge.copyWith(
                        color: _color,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text('/10',
                        style: AppTheme.bodySmall
                            .copyWith(color: AppTheme.muted, fontSize: 10)),
                  ],
                ),
              ],
            ),

            const SizedBox(width: 20),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _label,
                    style: AppTheme.headlineMedium.copyWith(color: _color),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pre-relapse risk score',
                    style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.muted,
                        fontSize: 11,
                        letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _description,
                    style: AppTheme.bodySmall
                        .copyWith(height: 1.6, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── 7-Day Chart ──────────────────────────────────────────────────────────

class _SevenDayChart extends StatelessWidget {
  final List<DailySignalSummary> summaries;
  const _SevenDayChart({required this.summaries});

  @override
  Widget build(BuildContext context) {
    final sorted = [...summaries]
      ..sort((a, b) => a.date.compareTo(b.date));

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('7-Day Risk Trend', style: AppTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('Pre-relapse risk score over time',
                style: AppTheme.bodySmall.copyWith(color: AppTheme.muted)),
            const SizedBox(height: 20),
            SizedBox(
              height: 120,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: 10,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: AppTheme.divider,
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (val, _) => Text(
                          val.toInt().toString(),
                          style: AppTheme.bodySmall
                              .copyWith(fontSize: 10, color: AppTheme.muted),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (val, _) {
                          final i = val.toInt();
                          if (i < 0 || i >= sorted.length) {
                            return const SizedBox.shrink();
                          }
                          final day = sorted[i].date;
                          return Text(
                            _dayLabel(day),
                            style: AppTheme.bodySmall.copyWith(
                                fontSize: 10, color: AppTheme.muted),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: sorted.asMap().entries.map((e) => FlSpot(
                            e.key.toDouble(),
                            e.value.preRelapseRiskScore,
                          )).toList(),
                      isCurved: true,
                      color: AppTheme.teal,
                      barWidth: 2.5,
                      dotData: FlDotData(
                        getDotPainter: (spot, _, __, ___) {
                          Color color = AppTheme.teal;
                          if (spot.y >= 6) color = AppTheme.crisis;
                          else if (spot.y >= 3.5) color = AppTheme.warning;
                          return FlDotCirclePainter(
                            radius: 4,
                            color: color,
                            strokeWidth: 0,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.teal.withOpacity(0.08),
                      ),
                    ),
                    // Risk threshold line at 6.0
                    LineChartBarData(
                      spots: List.generate(
                          sorted.length,
                          (i) => FlSpot(i.toDouble(), 6.0)),
                      color: AppTheme.crisis.withOpacity(0.3),
                      barWidth: 1,
                      dashArray: [4, 4],
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(show: false),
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

  String _dayLabel(DateTime dt) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[dt.weekday - 1];
  }
}

// ─── Signal Event Tile ────────────────────────────────────────────────────

class _SignalEventTile extends StatelessWidget {
  final SignalEvent event;
  const _SignalEventTile({required this.event});

  Color get _severityColor {
    switch (event.severity) {
      case AnomalySeverity.severe:   return AppTheme.crisis;
      case AnomalySeverity.moderate: return AppTheme.warning;
      case AnomalySeverity.mild:     return AppTheme.teal;
      default:                       return AppTheme.muted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPositive = event.type.higherIsBetter
        ? event.deltaFromBaseline > 0
        : event.deltaFromBaseline < 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _severityColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _severityColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _severityColor.withOpacity(0.3)),
            ),
            child: Icon(
              _signalIcon(event.type),
              color: _severityColor,
              size: 20,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(event.type.displayName,
                        style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    if (event.severity != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _severityColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          event.severity!.label,
                          style: AppTheme.bodySmall.copyWith(
                              color: _severityColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${event.rawValue.toStringAsFixed(1)} ${event.type.unit}  •  '
                  '${isPositive ? '↑' : '↓'} ${event.deltaFromBaseline.abs().toStringAsFixed(1)} SD from baseline',
                  style: AppTheme.bodySmall.copyWith(color: AppTheme.muted),
                ),
              ],
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatTime(event.timestamp),
                style: AppTheme.bodySmall
                    .copyWith(color: AppTheme.mutedDark, fontSize: 11),
              ),
              const SizedBox(height: 4),
              Text(
                event.source.icon,
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _signalIcon(SignalType type) {
    switch (type) {
      case SignalType.hrv:             return Icons.favorite_border_rounded;
      case SignalType.heartRate:       return Icons.monitor_heart_outlined;
      case SignalType.sleepScore:
      case SignalType.sleepDuration:   return Icons.bedtime_outlined;
      case SignalType.readinessScore:  return Icons.battery_charging_full_outlined;
      case SignalType.stressScore:     return Icons.psychology_outlined;
      case SignalType.activityLevel:   return Icons.directions_walk_rounded;
      case SignalType.bodyTemperature: return Icons.thermostat_outlined;
      case SignalType.spO2:            return Icons.air_outlined;
      case SignalType.respiratoryRate: return Icons.air_rounded;
      case SignalType.sessionEngagement:
      case SignalType.sessionDuration: return Icons.phone_android_outlined;
    }
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────

class _EmptySignals extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          const Icon(Icons.sensors_outlined,
              color: AppTheme.mutedDark, size: 48),
          const SizedBox(height: 16),
          Text(
            'No signals yet',
            style: AppTheme.headlineMedium.copyWith(color: AppTheme.muted),
          ),
          const SizedBox(height: 8),
          Text(
            'Connect a wearable device and Celion will start tracking '
            'your recovery signals.',
            style: AppTheme.bodySmall.copyWith(
                color: AppTheme.mutedDark, height: 1.6),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
