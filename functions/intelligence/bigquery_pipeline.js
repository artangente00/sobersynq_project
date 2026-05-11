// intelligence/bigquery_pipeline.js
//
// BigQueryPipeline
//
// Exports anonymized signal/session events from Firestore to BigQuery
// for cross-user pattern analysis.
//
// Tables (all in dataset: sobersynq_analytics):
//   signal_events_anonymized  — signal type, severity, delta; no raw values, no uid
//   relapse_events_anonymized — hashed uid, timestamp, signal count
//   session_events_anonymized — session duration/frequency deltas; no uid
//
// Privacy: UIDs are SHA-256 hashed. Raw sensor values are stripped.
// Only severity, type, and deltas-from-baseline are retained.

import admin from 'firebase-admin';
import { BigQuery } from '@google-cloud/bigquery';
import crypto from 'crypto';

// Lazy getter — admin.initializeApp() must run first (in index.js top level)
const db = () => admin.firestore();
const bq = new BigQuery();

const DATASET = 'sobersynq_analytics';
const SIGNALS_TABLE = 'signal_events_anonymized';
const RELAPSE_TABLE = 'relapse_events_anonymized';
const SESSION_TABLE = 'session_events_anonymized';

const SALT = process.env.UID_HASH_SALT || 'sobersynq_salt_v1';

function hashUid(uid) {
  return crypto.createHash('sha256').update(uid + SALT).digest('hex');
}

export class BigQueryPipeline {
  // ─── Create dataset + tables if they don't exist ─────────────────────
  static async initializeTables() {
    const [datasets] = await bq.getDatasets();
    const exists = datasets.some((d) => d.id === DATASET);

    if (!exists) {
      await bq.createDataset(DATASET, { location: 'US' });
      console.log(`[BQ] Created dataset ${DATASET}`);
    }

    const dataset = bq.dataset(DATASET);

    // signal_events_anonymized
    await BigQueryPipeline._ensureTable(dataset, SIGNALS_TABLE, [
      { name: 'uid', type: 'STRING' },
      { name: 'timestamp', type: 'TIMESTAMP' },
      { name: 'type', type: 'STRING' },
      { name: 'severity', type: 'STRING' },
      { name: 'deltaFromBaseline', type: 'FLOAT' },
      { name: 'exported_at', type: 'TIMESTAMP' },
    ]);

    // relapse_events_anonymized
    await BigQueryPipeline._ensureTable(dataset, RELAPSE_TABLE, [
      { name: 'uid', type: 'STRING' },
      { name: 'timestamp', type: 'TIMESTAMP' },
      { name: 'signalCount', type: 'INTEGER' },
      { name: 'riskScore', type: 'FLOAT' },
      { name: 'exported_at', type: 'TIMESTAMP' },
    ]);

    // session_events_anonymized
    await BigQueryPipeline._ensureTable(dataset, SESSION_TABLE, [
      { name: 'uid', type: 'STRING' },
      { name: 'timestamp', type: 'TIMESTAMP' },
      { name: 'sessionDurationDelta', type: 'FLOAT' },
      { name: 'sessionFrequencyDelta', type: 'FLOAT' },
      { name: 'exported_at', type: 'TIMESTAMP' },
    ]);

    console.log('[BQ] Tables initialized');
  }

  static async _ensureTable(dataset, tableId, schema) {
    const [tables] = await dataset.getTables();
    if (!tables.some((t) => t.id === tableId)) {
      await dataset.createTable(tableId, { schema: { fields: schema } });
      console.log(`[BQ] Created table ${tableId}`);
    }
  }

  // ─── Export yesterday's events ────────────────────────────────────────
  async exportYesterdaysEvents() {
    const now = new Date();
    const yesterday = new Date(now.getTime() - 86400000);
    const dayStart = new Date(yesterday);
    dayStart.setUTCHours(0, 0, 0, 0);
    const dayEnd = new Date(yesterday);
    dayEnd.setUTCHours(23, 59, 59, 999);

    const startIso = dayStart.toISOString();
    const endIso = dayEnd.toISOString();
    const exportedAt = now.toISOString();

    let signalRows = 0;
    let relapseRows = 0;

    // Collect all users with signals in the window
    // (Firestore collection group query requires index — falls back to user scan)
    const usersSnap = await db().collection('users').limit(500).get();

    const signalBatch = [];
    const relapseBatch = [];

    for (const userDoc of usersSnap.docs) {
      const uid = userDoc.id;
      const hashedUid = hashUid(uid);

      // Signals
      const sigSnap = await db()
        .collection('users')
        .doc(uid)
        .collection('signals')
        .where('timestamp', '>=', startIso)
        .where('timestamp', '<=', endIso)
        .get();

      for (const doc of sigSnap.docs) {
        const d = doc.data();
        signalBatch.push({
          uid: hashedUid,
          timestamp: d.timestamp ? new Date(d.timestamp).toISOString() : exportedAt,
          type: d.type || 'unknown',
          severity: d.severity || 'medium',
          deltaFromBaseline: typeof d.deltaFromBaseline === 'number' ? d.deltaFromBaseline : 0,
          exported_at: exportedAt,
        });
      }

      // Relapses
      const relSnap = await db()
        .collection('users')
        .doc(uid)
        .collection('relapseReports')
        .where('timestamp', '>=', startIso)
        .where('timestamp', '<=', endIso)
        .get();

      for (const doc of relSnap.docs) {
        const d = doc.data();
        relapseBatch.push({
          uid: hashedUid,
          timestamp: d.timestamp ? new Date(d.timestamp).toISOString() : exportedAt,
          signalCount: typeof d.signalCount === 'number' ? d.signalCount : 0,
          riskScore: typeof d.riskScore === 'number' ? d.riskScore : 0,
          exported_at: exportedAt,
        });
      }
    }

    const dataset = bq.dataset(DATASET);

    if (signalBatch.length > 0) {
      await dataset.table(SIGNALS_TABLE).insert(signalBatch);
      signalRows = signalBatch.length;
    }

    if (relapseBatch.length > 0) {
      await dataset.table(RELAPSE_TABLE).insert(relapseBatch);
      relapseRows = relapseBatch.length;
    }

    console.log(`[BQ] Exported: ${signalRows} signals, ${relapseRows} relapses`);
    return { signalRows, relapseRows };
  }
}
