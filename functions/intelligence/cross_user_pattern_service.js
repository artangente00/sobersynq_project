// intelligence/cross_user_pattern_service.js
//
// CrossUserPatternService
//
// Analyzes anonymized signal data across the user population via BigQuery
// to find patterns that predict relapse better than individual baselines.
//
// Runs on a weekly Cloud Scheduler. Results are published to Firestore
// `patternModels` collection for Flutter clients to download.
//
// Privacy: Only anonymized, aggregated events go to BigQuery (no PII, no raw values).
// Minimum group size k=10 enforced before any pattern is published.

import admin from 'firebase-admin';
import { BigQuery } from '@google-cloud/bigquery';
import { SIGNAL_WEIGHTS } from './types.js';

// Lazy getter — admin.initializeApp() must run first (in index.js top level)
const db = () => admin.firestore();
const bq = new BigQuery();

const DATASET = 'sobersynq_analytics';
const SIGNALS_TABLE = 'signal_events_anonymized';
const RELAPSE_TABLE = 'relapse_events_anonymized';
const MIN_GROUP_SIZE = 10;

export class CrossUserPatternService {
  // ─── Main weekly analysis run ────────────────────────────────────────
  async runWeeklyAnalysis() {
    console.log('[CrossUser] Starting cross-user pattern analysis...');

    await Promise.all([
      this._analyzeSignalClusterPatterns(),
      this._analyzeTemporalPatterns(),
      this._analyzeBehavioralPatterns(),
      this._computePopulationBaselines(),
    ]);

    console.log('[CrossUser] Analysis complete.');
  }

  // ─── 1. Signal cluster patterns ──────────────────────────────────────
  async _analyzeSignalClusterPatterns() {
    const query = `
      WITH relapse_windows AS (
        SELECT
          r.uid,
          r.timestamp AS relapse_time,
          s.type AS signal_type,
          s.severity,
          s.deltaFromBaseline,
          COUNT(*) OVER (PARTITION BY r.uid, r.timestamp, s.type) AS signal_count
        FROM \`${DATASET}.${RELAPSE_TABLE}\` r
        JOIN \`${DATASET}.${SIGNALS_TABLE}\` s
          ON r.uid = s.uid
          AND s.timestamp BETWEEN
            TIMESTAMP_SUB(r.timestamp, INTERVAL 7 DAY)
            AND r.timestamp
        WHERE r.timestamp >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 180 DAY)
      ),
      cluster_counts AS (
        SELECT
          signal_type,
          severity,
          COUNT(DISTINCT uid) AS user_count,
          COUNT(*) AS event_count,
          AVG(ABS(deltaFromBaseline)) AS avg_deviation
        FROM relapse_windows
        GROUP BY signal_type, severity
        HAVING COUNT(DISTINCT uid) >= ${MIN_GROUP_SIZE}
      ),
      total_relapses AS (
        SELECT COUNT(DISTINCT uid) AS total
        FROM \`${DATASET}.${RELAPSE_TABLE}\`
        WHERE timestamp >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 180 DAY)
      )
      SELECT
        c.signal_type,
        c.severity,
        c.user_count,
        c.event_count,
        c.avg_deviation,
        SAFE_DIVIDE(c.user_count, t.total) AS prevalence,
        t.total AS total_relapses
      FROM cluster_counts c
      CROSS JOIN total_relapses t
      ORDER BY prevalence DESC
    `;

    try {
      const [rows] = await bq.query({ query });
      if (!rows || rows.length === 0) return;

      const signalPrevalence = {};
      let totalRelapses = 0;

      for (const row of rows) {
        const type = row.signal_type;
        const prevalence = row.prevalence ?? 0;
        if (prevalence > 0.1) signalPrevalence[type] = prevalence;
        totalRelapses = row.total_relapses;
      }

      const topSignals = Object.entries(signalPrevalence)
        .sort(([, a], [, b]) => b - a)
        .slice(0, 6)
        .map(([type]) => type);

      if (topSignals.length < 2) return;

      const prevalenceValues = Object.values(signalPrevalence);
      const avgPrevalence = prevalenceValues.reduce((a, b) => a + b, 0) / prevalenceValues.length;

      const pattern = {
        id: 'signal_cluster_v1',
        patternType: 'signal_cluster',
        description: `Top pre-relapse signal combination: ${topSignals.slice(0, 3).join(', ')}`,
        prevalence: avgPrevalence,
        riskMultiplier: this._computeRiskMultiplier(signalPrevalence),
        signals: topSignals,
        lastUpdated: new Date().toISOString(),
      };

      await db().collection('patternModels').doc('signal_cluster_v1').set(pattern, { merge: true });
      console.log(`[CrossUser] Signal cluster updated: ${topSignals.join(', ')}, n=${totalRelapses}`);
    } catch (err) {
      console.error('[CrossUser] Signal cluster analysis failed:', err);
    }
  }

  // ─── 2. Temporal patterns ─────────────────────────────────────────────
  async _analyzeTemporalPatterns() {
    const query = `
      WITH relapse_timing AS (
        SELECT
          uid,
          timestamp,
          EXTRACT(DAYOFWEEK FROM timestamp) AS day_of_week
        FROM \`${DATASET}.${RELAPSE_TABLE}\`
        WHERE timestamp >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 365 DAY)
      ),
      day_counts AS (
        SELECT
          day_of_week,
          COUNT(*) AS relapse_count,
          COUNT(DISTINCT uid) AS user_count
        FROM relapse_timing
        GROUP BY day_of_week
        HAVING COUNT(DISTINCT uid) >= ${MIN_GROUP_SIZE}
      ),
      total AS (
        SELECT COUNT(*) AS total FROM relapse_timing
      )
      SELECT
        d.day_of_week,
        d.relapse_count,
        d.user_count,
        SAFE_DIVIDE(d.relapse_count, t.total) AS day_prevalence
      FROM day_counts d
      CROSS JOIN total t
      ORDER BY day_prevalence DESC
      LIMIT 3
    `;

    try {
      const [rows] = await bq.query({ query });
      if (!rows || rows.length === 0) return;

      const dayNames = ['', 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
      const highRiskDays = rows
        .filter((r) => (r.day_prevalence ?? 0) > 1 / 7)
        .map((r) => dayNames[r.day_of_week] ?? `Day ${r.day_of_week}`);

      if (highRiskDays.length === 0) return;

      const pattern = {
        id: 'temporal_weekly_v1',
        patternType: 'temporal',
        description: `Higher relapse rates on: ${highRiskDays.join(', ')}`,
        prevalence: rows[0].day_prevalence ?? 0,
        riskMultiplier: 1.2,
        signals: [],
        lastUpdated: new Date().toISOString(),
      };

      await db().collection('patternModels').doc('temporal_weekly_v1').set(pattern, { merge: true });
      console.log(`[CrossUser] Temporal pattern updated: ${highRiskDays.join(', ')}`);
    } catch (err) {
      console.error('[CrossUser] Temporal pattern analysis failed:', err);
    }
  }

  // ─── 3. Behavioral disengagement patterns ────────────────────────────
  async _analyzeBehavioralPatterns() {
    const query = `
      WITH session_before_relapse AS (
        SELECT
          r.uid,
          AVG(s.sessionDurationDelta) AS avg_duration_delta,
          AVG(s.sessionFrequencyDelta) AS avg_frequency_delta,
          COUNT(s.uid) AS session_count
        FROM \`${DATASET}.${RELAPSE_TABLE}\` r
        JOIN \`${DATASET}.session_events_anonymized\` s
          ON r.uid = s.uid
          AND s.timestamp BETWEEN
            TIMESTAMP_SUB(r.timestamp, INTERVAL 5 DAY)
            AND r.timestamp
        WHERE r.timestamp >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 180 DAY)
        GROUP BY r.uid
        HAVING session_count >= 2
      )
      SELECT
        AVG(avg_duration_delta) AS mean_duration_delta,
        AVG(avg_frequency_delta) AS mean_frequency_delta,
        COUNT(*) AS sample_size
      FROM session_before_relapse
      HAVING COUNT(*) >= ${MIN_GROUP_SIZE}
    `;

    try {
      const [rows] = await bq.query({ query });
      if (!rows || rows.length === 0) return;

      const row = rows[0];
      const durationDelta = row.mean_duration_delta ?? 0;
      const freqDelta = row.mean_frequency_delta ?? 0;

      if (durationDelta < -0.2 || freqDelta < -0.2) {
        const pattern = {
          id: 'behavioral_disengagement_v1',
          patternType: 'behavioral',
          description: 'App session length and frequency drop significantly 3–5 days before relapse',
          prevalence: Math.abs(durationDelta),
          riskMultiplier: 1.35,
          signals: ['sessionEngagement', 'sessionDuration'],
          lastUpdated: new Date().toISOString(),
        };

        await db().collection('patternModels').doc('behavioral_disengagement_v1').set(pattern, { merge: true });
        console.log('[CrossUser] Behavioral disengagement pattern updated');
      }
    } catch (err) {
      console.error('[CrossUser] Behavioral pattern analysis failed:', err);
    }
  }

  // ─── 4. Population baselines ──────────────────────────────────────────
  async _computePopulationBaselines() {
    const query = `
      SELECT
        type AS signal_type,
        AVG(deltaFromBaseline) AS population_mean,
        STDDEV(deltaFromBaseline) AS population_std,
        COUNT(DISTINCT uid) AS user_count
      FROM \`${DATASET}.${SIGNALS_TABLE}\`
      WHERE timestamp >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 90 DAY)
      GROUP BY type
      HAVING COUNT(DISTINCT uid) >= ${MIN_GROUP_SIZE}
    `;

    try {
      const [rows] = await bq.query({ query });
      if (!rows || rows.length === 0) return;

      const baselines = {};
      for (const row of rows) {
        baselines[row.signal_type] = {
          mean: row.population_mean,
          std: row.population_std,
          userCount: row.user_count,
        };
      }

      await db().collection('patternModels').doc('population_baselines_v1').set({
        baselines,
        lastUpdated: new Date().toISOString(),
        userCount: rows[0]?.user_count ?? 0,
      }, { merge: true });

      console.log(`[CrossUser] Population baselines updated for ${rows.length} signal types`);
    } catch (err) {
      console.error('[CrossUser] Population baseline analysis failed:', err);
    }
  }

  // ─── Risk multiplier from signal prevalence ───────────────────────────
  _computeRiskMultiplier(signalPrevalence) {
    const entries = Object.entries(signalPrevalence);
    if (entries.length === 0) return 1.0;

    const weightedSum = entries.reduce((acc, [type, prevalence]) => {
      return acc + (SIGNAL_WEIGHTS[type] ?? 1.0) * (prevalence ?? 0);
    }, 0);

    return Math.min(1.0 + weightedSum * 0.1, 2.5);
  }
}
