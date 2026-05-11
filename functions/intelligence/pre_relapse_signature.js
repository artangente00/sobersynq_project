// intelligence/pre_relapse_signature.js
//
// PreRelapseSignatureService
//
// When a relapse is reported:
//   1. Captures the preceding 3–7 day signal window
//   2. Stores anonymized relapse event in relapseEvents collection
//   3. Tags signal events as pre-relapse markers
//   4. Updates shared PreRelapseSignature model with Bayesian blending
//
// Privacy: UIDs are SHA-256 hashed. No PII in pattern data.
// Minimum 10 relapse events before a model is published.

import admin from 'firebase-admin';
import { SIGNAL_WEIGHTS, SEVERITY_WEIGHTS } from './types.js';

// Lazy getter — admin.initializeApp() must run first (in index.js top level)
const db = () => admin.firestore();

export class PreRelapseSignatureService {
  // ─── Called when user reports a relapse ──────────────────────────────
  async processRelapseEvent(hashedUid, userId, timestamp) {
    const window = await this._fetchSignalWindow(userId, timestamp, 7);
    if (!window || window.events.length < 3) return;

    const eventId = `${hashedUid}_${timestamp.getTime()}`;
    await db().collection('relapseEvents').doc(eventId).set({
      uid: hashedUid,
      timestamp: timestamp.toISOString(),
      precedingWindowId: eventId,
      signalSnapshot: window,
      reportedBy: 'user',
      processedAt: new Date().toISOString(),
    });

    await this._tagSignalWindow(userId, timestamp, 7);
    await this.updateSignatureModel();
  }

  // ─── Fetch signal window preceding a relapse ──────────────────────────
  async _fetchSignalWindow(userId, relapseTime, days) {
    const windowEnd = relapseTime;
    const windowStart = new Date(relapseTime.getTime() - days * 86400000);

    const snap = await db()
      .collection('users')
      .doc(userId)
      .collection('signals')
      .where('timestamp', '>=', windowStart.toISOString())
      .where('timestamp', '<=', windowEnd.toISOString())
      .orderBy('timestamp', 'asc')
      .get();

    if (snap.empty) return null;

    const events = snap.docs.map((doc) => doc.data());
    const riskScore = this.computeWindowRiskScore(events);
    const signalTypes = [...new Set(events.map((e) => e.type))];

    return {
      windowStart: windowStart.toISOString(),
      windowEnd: windowEnd.toISOString(),
      events,
      riskScore,
      signalTypes,
    };
  }

  // ─── Tag preceding signals as pre-relapse markers ─────────────────────
  async _tagSignalWindow(userId, relapseTime, days) {
    const windowStart = new Date(relapseTime.getTime() - days * 86400000);

    const snap = await db()
      .collection('users')
      .doc(userId)
      .collection('signals')
      .where('timestamp', '>=', windowStart.toISOString())
      .where('timestamp', '<=', relapseTime.toISOString())
      .get();

    const batch = db().batch();
    snap.docs.forEach((doc) => {
      batch.update(doc.ref, { flaggedForPattern: true });
    });
    await batch.commit();
  }

  // ─── Build/update the signature model from all relapse events ─────────
  async updateSignatureModel() {
    const MIN_SAMPLES = 10;

    const relapseSnap = await db()
      .collection('relapseEvents')
      .orderBy('timestamp', 'desc')
      .limit(500)
      .get();

    if (relapseSnap.size < MIN_SAMPLES) return;

    const allWindows = relapseSnap.docs.map((doc) => doc.data().signalSnapshot);

    const signalPresence = {};
    const signalSeverity = {};

    for (const window of allWindows) {
      if (!window || !Array.isArray(window.events)) continue;
      const seenTypes = new Set();
      for (const event of window.events) {
        if (!seenTypes.has(event.type)) {
          signalPresence[event.type] = (signalPresence[event.type] ?? 0) + 1;
          seenTypes.add(event.type);
        }
        if (event.severity) {
          signalSeverity[event.type] = signalSeverity[event.type] ?? [];
          signalSeverity[event.type].push(SEVERITY_WEIGHTS[event.severity] ?? 1.0);
        }
      }
    }

    const n = allWindows.length;
    const learnedWeights = {};

    for (const [type, count] of Object.entries(signalPresence)) {
      const prevalence = count / n;
      const baseWeight = SIGNAL_WEIGHTS[type] ?? 1.0;
      const alpha = 0.4;
      const beta = 0.6;
      const severities = signalSeverity[type] ?? [1.0];
      const avgSeverityWeight = severities.reduce((a, b) => a + b, 0) / severities.length;
      learnedWeights[type] = alpha * baseWeight + beta * (prevalence * avgSeverityWeight * 3.0);
    }

    const highRiskWindows = allWindows.filter((w) => w && w.riskScore >= 6.0);
    const precision = highRiskWindows.length / n;

    const signature = {
      id: 'global_v1',
      signalWeights: learnedWeights,
      precisionScore: Math.min(precision, 1.0),
      recallScore: highRiskWindows.length / Math.max(n, 1),
      sampleSize: n,
      lastUpdated: new Date().toISOString(),
      minDaysPattern: 3,
      maxDaysPattern: 7,
    };

    await db().collection('patternModels').doc('preRelapse_global_v1').set(signature, { merge: true });
    console.log(`[Signature] Updated model: n=${n}, precision=${precision.toFixed(3)}`);
  }

  // ─── Compute risk score for a signal window ───────────────────────────
  computeWindowRiskScore(events) {
    if (!events || events.length === 0) return 0;

    let score = 0;
    for (const event of events) {
      const baseWeight = SIGNAL_WEIGHTS[event.type] ?? 1.0;
      const severityWeight = event.severity ? (SEVERITY_WEIGHTS[event.severity] ?? 0) : 0;
      score += baseWeight * severityWeight;
    }

    const uniqueTypes = new Set(events.map((e) => e.type)).size;
    if (uniqueTypes >= 3) score *= 1.3;
    if (uniqueTypes >= 5) score *= 1.5;

    return Math.min(score, 10.0);
  }

  // ─── Apply learned model to current user signals ──────────────────────
  async scoreUserWithLearnedModel(events) {
    if (!events || events.length === 0) return 0;

    const modelDoc = await db().collection('patternModels').doc('preRelapse_global_v1').get();

    if (!modelDoc.exists) {
      return this.computeWindowRiskScore(events);
    }

    const model = modelDoc.data();
    const learnedWeights = model.signalWeights ?? {};

    let score = 0;
    for (const event of events) {
      const weight = learnedWeights[event.type] ?? SIGNAL_WEIGHTS[event.type] ?? 1.0;
      const severityWeight = event.severity ? (SEVERITY_WEIGHTS[event.severity] ?? 0) : 0;
      score += weight * severityWeight;
    }

    const uniqueTypes = new Set(events.map((e) => e.type)).size;
    if (uniqueTypes >= 3) score *= 1.3;
    if (uniqueTypes >= 5) score *= 1.5;

    return Math.min(score, 10.0);
  }
}
