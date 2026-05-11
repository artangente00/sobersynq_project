// index.js (Node 18+ runtime, ES modules)
import admin from "firebase-admin";
import * as functions from "firebase-functions/v1";
import crypto from "crypto";

// ── Phase 4: Intelligence Layer ──────────────────────────────────────────────
import { PreRelapseSignatureService } from "./intelligence/pre_relapse_signature.js";
import { HotZoneService } from "./intelligence/hot_zone_service.js";
import { CrossUserPatternService } from "./intelligence/cross_user_pattern_service.js";
import { BigQueryPipeline } from "./intelligence/bigquery_pipeline.js";

admin.initializeApp();
const db = admin.firestore();

// ── HIPAA Audit Logging ───────────────────────────────────────────────────────
// Writes an immutable audit record to auditLogs/{auto-id}.
// Never include PHI in the log — only action type, hashed UID, and resource path.
async function _writeAuditLog({ action, hashedUid, resource, metadata = {} }) {
  try {
    await db.collection("auditLogs").add({
      action,               // e.g. "PHI_CREATED", "AUTH_SIGN_IN"
      hashedUid,            // SHA-256 of the real UID — never the raw UID
      resource,             // Firestore path, e.g. "users/{uid}/relapseReports/{id}"
      metadata,             // non-PHI context: riskBand, severity, etc.
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (err) {
    // Never let an audit failure crash the main function.
    functions.logger.error("[Audit] write failed:", err);
  }
}

/* ─────────────────────────────────────────
 *  Helper: collect all FCM tokens for a set of userIds
 *  (supports both single `fcmToken` and map `fcmTokens`)
 * ───────────────────────────────────────── */
async function getTokensForUids(uids) {
  if (!Array.isArray(uids) || uids.length === 0) return [];

  const userRefs = uids.map((uid) => db.collection("users").doc(uid));
  const userSnaps = await db.getAll(...userRefs);

  const tokens = [];
  for (const snap of userSnaps) {
    if (!snap.exists) continue;
    const data = snap.data() || {};

    // Legacy single token
    if (typeof data.fcmToken === "string" && data.fcmToken.length > 0) {
      tokens.push(data.fcmToken);
    }

    // New multi-token map: { tokenId: tokenString }
    const map = data.fcmTokens || {};
    Object.values(map).forEach((t) => {
      if (typeof t === "string" && t.length > 0) tokens.push(t);
    });
  }
  return tokens;
}

/* ─────────────────────────────────────────
 *  🔔 SOS CREATED trigger
 *  Path: sober_events/{eventId}/sos_signals/{signalId}
 *
 *  When a user taps the SOS button and we create an SOS document:
 *    → Notify ONLY users who are checked in to that SAME event,
 *      excluding the SOS sender.
 * ───────────────────────────────────────── */
export const onSosSignalCreated = functions.firestore
  .document("sober_events/{eventId}/sos_signals/{signalId}")
  .onCreate(async (snap, context) => {
    const { eventId, signalId } = context.params;
    const sos = snap.data();
    if (!sos) return null;

    const senderUid = sos.senderUid;
    const senderName = sos.senderName || "Sober ally";
    const eventName = sos.eventName || "Sober Event";
    const message =
      sos.message ||
      "Someone at your event just triggered a Sober Signal. Tap to open and help.";

    const lat = sos.lat;
    const lng = sos.lng;

    console.log("[SOS] New SOS created", {
      eventId,
      signalId,
      senderUid,
      eventName,
    });

    // 1) Get everyone checked into THIS event
    const checkinsSnap = await db
      .collection("sober_events")
      .doc(eventId)
      .collection("checkins")
      .get();

    const recipientUids = checkinsSnap.docs
      .map((d) => d.id)
      .filter((uid) => uid && uid !== senderUid);

    if (recipientUids.length === 0) {
      console.log("[SOS] No checked-in recipients for event", eventId);
      return null;
    }

    console.log("[SOS] Recipient UIDs for new SOS:", recipientUids);

    // 2) Fetch FCM tokens for those checked-in users only
    const tokens = await getTokensForUids(recipientUids);
    if (!tokens.length) {
      console.log("[SOS] No FCM tokens for checked-in recipients.");
      return null;
    }

    console.log(`[SOS] Sending initial SOS to ${tokens.length} token(s)`);

    const payload = {
      notification: {
        title: `${senderName} needs support at ${eventName}`,
        body: message,
      },
      data: {
        type: "sos",
        eventId,
        signalId,
        senderUid: senderUid || "",
        senderName,
        eventName,
        sosLat: String(lat ?? ""),
        sosLng: String(lng ?? ""),
      },
    };

    const resp = await admin.messaging().sendEachForMulticast({
      tokens,
      ...payload,
    });

    console.log(
      "[SOS] Initial SOS notification sent, success:",
      resp.successCount,
      "failure:",
      resp.failureCount
    );
    return null;
  });

/* -------------------------------------------------------------------------- */
/*                              Scholarship Feature                           */
/* -------------------------------------------------------------------------- */

const MAX_SCHOLARSHIP_VIDEOS_PER_DAY = 4;
const VERIFICATION_MAX_ATTEMPTS = 2;
const VERIFICATION_PASS_THRESHOLD = 0.8;

function requireAuth(context) {
  const uid = context?.auth?.uid;
  if (!uid) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Authentication required."
    );
  }
  return uid;
}

async function requireAuthOrIdToken(data, context) {
  const uid = context?.auth?.uid;
  if (uid) return uid;

  const idToken = data?.idToken;
  if (typeof idToken === "string" && idToken.trim().length > 0) {
    console.log("[Scholarship] Falling back to idToken verification", {
      tokenLength: idToken.length,
      hasAuthorizationHeader: !!context?.rawRequest?.headers?.authorization,
      hasAppCheckHeader: !!context?.rawRequest?.headers?.["x-firebase-appcheck"],
      appId: context?.app?.appId || null,
    });
    try {
      const decoded = await admin.auth().verifyIdToken(idToken);
      if (decoded?.uid) return decoded.uid;
    } catch (e) {
      console.log("[Scholarship] verifyIdToken failed:", {
        message: String(e),
      });
    }
  }

  throw new functions.https.HttpsError(
    "unauthenticated",
    "Authentication required."
  );
}

function yyyyMmDd(date) {
  const y = date.getUTCFullYear();
  const m = String(date.getUTCMonth() + 1).padStart(2, "0");
  const d = String(date.getUTCDate()).padStart(2, "0");
  return `${y}${m}${d}`;
}

function pickRewardHours(durationSeconds) {
  const s = Number(durationSeconds || 0);
  if (s <= 30) return 3;
  if (s <= 60) return 8;
  if (s <= 120) return 24;
  return 24;
}

function sanitizeQuestionsForClient(rawQuestions) {
  if (!Array.isArray(rawQuestions)) return [];
  return rawQuestions
    .filter((q) => q && typeof q === "object")
    .map((q, idx) => {
      const id = String(q.id || `q${idx + 1}`);
      const prompt = String(q.prompt || "");
      const options = Array.isArray(q.options)
        ? q.options.map((o) => String(o)).filter((s) => s.trim().length > 0)
        : [];
      return { id, prompt, options };
    })
    .filter((q) => q.id && q.prompt.trim().length > 0 && q.options.length >= 2);
}

async function writeScholarshipAnalytics(event) {
  try {
    await db.collection("scholarship_analytics").add({
      ...event,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (e) {
    console.log("[Scholarship] Analytics write failed:", e);
  }
}

async function bumpAdvertiserStats(advertiserId, deltas) {
  if (!advertiserId) return;
  const ref = db.collection("advertiser_stats").doc(String(advertiserId));
  const inc = admin.firestore.FieldValue.increment;
  const payload = { updatedAt: admin.firestore.FieldValue.serverTimestamp() };
  Object.entries(deltas || {}).forEach(([k, v]) => {
    if (typeof v === "number" && Number.isFinite(v)) payload[k] = inc(v);
  });
  try {
    await ref.set(payload, { merge: true });
  } catch (e) {
    console.log("[Scholarship] Advertiser stats update failed:", e);
  }
}

function requireAdmin(context) {
  if (!context?.auth) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "You must be signed in."
    );
  }
  // Set this custom claim on your admin account:
  // Firebase Auth -> Users -> (user) -> Custom claims: { "admin": true }
  if (context.auth.token?.admin !== true) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "Admin only."
    );
  }
  return context.auth.uid;
}

export const scholarshipSeedVideos = functions.https.onCall(async (data, context) => {
  const uid = requireAdmin(context);

  const now = admin.firestore.FieldValue.serverTimestamp();

  // NOTE: These are SAMPLE creatives for testing the flow.
  // For real ads, you must integrate an ad network (e.g. AdMob Rewarded) or
  // provide an advertiser upload pipeline that writes into `scholarship_videos`.
  const seeds = [
    {
      id: "sample_big_buck_bunny_60",
      title: "Sponsored Video (Sample) - 1 Minute",
      description: "Sample sponsored video for testing (Big Buck Bunny).",
      videoUrl:
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4",
      thumbnailUrl:
        "https://peach.blender.org/wp-content/uploads/title_anouncement.jpg",
      durationSeconds: 60,
      advertiserId: "sample_advertiser",
      active: true,
      questions: [
        {
          id: "q1",
          prompt: "What animal is featured in this video?",
          options: ["Bunny", "Shark", "Lion"],
          correctIndex: 0,
        },
        {
          id: "q2",
          prompt: "Is this a sample sponsored video?",
          options: ["Yes", "No"],
          correctIndex: 0,
        },
      ],
    },
    {
      id: "sample_sintel_30",
      title: "Sponsored Video (Sample) - 30 Seconds",
      description: "Sample sponsored video for testing (Sintel trailer).",
      videoUrl:
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/Sintel.mp4",
      thumbnailUrl:
        "https://download.blender.org/durian/trailer/sintel_trailer-480p.jpg",
      durationSeconds: 30,
      advertiserId: "sample_advertiser",
      active: true,
      questions: [
        {
          id: "q1",
          prompt: "What is the name of this sample video?",
          options: ["Sintel", "Tears of Steel", "Elephants Dream"],
          correctIndex: 0,
        },
      ],
    },
  ];

  const batch = db.batch();
  let upserts = 0;
  for (const seed of seeds) {
    const ref = db.collection("scholarship_videos").doc(seed.id);
    batch.set(
      ref,
      {
        title: String(seed.title || ""),
        description: String(seed.description || ""),
        videoUrl: String(seed.videoUrl || ""),
        thumbnailUrl: seed.thumbnailUrl ? String(seed.thumbnailUrl) : null,
        durationSeconds: Number(seed.durationSeconds || 0),
        advertiserId: seed.advertiserId ? String(seed.advertiserId) : null,
        active: seed.active === true,
        questions: Array.isArray(seed.questions) ? seed.questions : [],
        seededBy: uid,
        updatedAt: now,
        createdAt: now,
      },
      { merge: true }
    );
    upserts += 1;
  }
  await batch.commit();

  return { ok: true, upserts };
});

export const scholarshipGetHome = functions.https.onCall(async (data, context) => {
  console.log("[Scholarship] scholarshipGetHome context", {
    authUid: context?.auth?.uid || null,
    appId: context?.app?.appId || null,
    hasAuthorizationHeader: !!context?.rawRequest?.headers?.authorization,
    hasAppCheckHeader: !!context?.rawRequest?.headers?.["x-firebase-appcheck"],
  });
  const uid = await requireAuthOrIdToken(data, context);
  const todayKey = yyyyMmDd(new Date());

  const [dailySnap, videosSnap] = await Promise.all([
    db
      .collection("users")
      .doc(uid)
      .collection("scholarship_daily")
      .doc(todayKey)
      .get(),
    db
      .collection("scholarship_videos")
      .where("active", "==", true)
      .limit(25)
      .get(),
  ]);

  const daily = dailySnap.exists ? dailySnap.data() || {} : {};
  const startedCount = Number(daily.startedCount || 0);
  const remainingToday = Math.max(
    0,
    MAX_SCHOLARSHIP_VIDEOS_PER_DAY - startedCount
  );

  const now = admin.firestore.Timestamp.now();
  const creditsQuery = await db
    .collection("users")
    .doc(uid)
    .collection("scholarship_credits")
    .where("isActive", "==", true)
    .orderBy("expiresAt", "desc")
    .limit(50)
    .get();

  let activeHours = 0;
  let maxExpiresAt = null;
  for (const doc of creditsQuery.docs) {
    const c = doc.data() || {};
    const expiresAt = c.expiresAt;
    if (!expiresAt || expiresAt.toMillis() <= now.toMillis()) continue;
    activeHours += Number(c.hoursGranted || 0);
    if (!maxExpiresAt || expiresAt.toMillis() > maxExpiresAt.toMillis()) {
      maxExpiresAt = expiresAt;
    }
  }

  const videos = videosSnap.docs.map((d) => {
    const v = d.data() || {};
    return {
      id: d.id,
      title: String(v.title || ""),
      description: String(v.description || ""),
      videoUrl: String(v.videoUrl || ""),
      thumbnailUrl: v.thumbnailUrl ? String(v.thumbnailUrl) : null,
      durationSeconds: Number(v.durationSeconds || 0),
      advertiserId: v.advertiserId ? String(v.advertiserId) : null,
      questions: [],
    };
  });

  await writeScholarshipAnalytics({
    type: "home_view",
    uid,
    todayKey,
  });

  return {
    remainingToday,
    credits: {
      isActive: !!maxExpiresAt,
      expiresAt: maxExpiresAt || null,
      activeHours,
    },
    videos,
  };
});

export const scholarshipStartVideo = functions.https.onCall(async (data, context) => {
  console.log("[Scholarship] scholarshipStartVideo context", {
    authUid: context?.auth?.uid || null,
    appId: context?.app?.appId || null,
    hasAuthorizationHeader: !!context?.rawRequest?.headers?.authorization,
    hasAppCheckHeader: !!context?.rawRequest?.headers?.["x-firebase-appcheck"],
  });
  const uid = await requireAuthOrIdToken(data, context);
  const videoId = String(data?.videoId || "").trim();
  if (!videoId) {
    throw new functions.https.HttpsError("invalid-argument", "Missing videoId.");
  }

  const todayKey = yyyyMmDd(new Date());
  const userRef = db.collection("users").doc(uid);
  const dailyRef = userRef.collection("scholarship_daily").doc(todayKey);
  const videoRef = db.collection("scholarship_videos").doc(videoId);
  const sessionRef = userRef.collection("scholarship_sessions").doc();

  const result = await db.runTransaction(async (tx) => {
    const [dailySnap, videoSnap] = await Promise.all([
      tx.get(dailyRef),
      tx.get(videoRef),
    ]);

    if (!videoSnap.exists) {
      throw new functions.https.HttpsError("not-found", "Video not found.");
    }
    const video = videoSnap.data() || {};
    if (video.active !== true) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "This video is not currently available."
      );
    }

    const daily = dailySnap.exists ? dailySnap.data() || {} : {};
    const startedCount = Number(daily.startedCount || 0);
    if (startedCount >= MAX_SCHOLARSHIP_VIDEOS_PER_DAY) {
      throw new functions.https.HttpsError(
        "resource-exhausted",
        "Daily scholarship video limit reached."
      );
    }

    tx.set(
      dailyRef,
      {
        startedCount: admin.firestore.FieldValue.increment(1),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    const durationSeconds = Number(video.durationSeconds || 0);
    tx.set(sessionRef, {
      videoId,
      advertiserId: video.advertiserId ? String(video.advertiserId) : null,
      durationSeconds,
      todayKey,
      startedAt: admin.firestore.FieldValue.serverTimestamp(),
      watchedComplete: false,
      watchedCompleteAt: null,
      verificationAttempts: 0,
      passed: false,
      awarded: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    const questions = sanitizeQuestionsForClient(video.questions);
    return {
      sessionId: sessionRef.id,
      video: {
        id: videoSnap.id,
        title: String(video.title || ""),
        description: String(video.description || ""),
        videoUrl: String(video.videoUrl || ""),
        thumbnailUrl: video.thumbnailUrl ? String(video.thumbnailUrl) : null,
        durationSeconds,
        advertiserId: video.advertiserId ? String(video.advertiserId) : null,
        questions,
      },
    };
  });

  await writeScholarshipAnalytics({
    type: "video_start",
    uid,
    videoId,
    sessionId: result.sessionId,
    todayKey,
  });
  await bumpAdvertiserStats(result.video?.advertiserId, { views: 1 });

  return result;
});

export const scholarshipMarkWatchedComplete = functions.https.onCall(
  async (data, context) => {
    console.log("[Scholarship] scholarshipMarkWatchedComplete context", {
      authUid: context?.auth?.uid || null,
      appId: context?.app?.appId || null,
      hasAuthorizationHeader: !!context?.rawRequest?.headers?.authorization,
      hasAppCheckHeader: !!context?.rawRequest?.headers?.["x-firebase-appcheck"],
    });
    const uid = await requireAuthOrIdToken(data, context);
    const sessionId = String(data?.sessionId || "").trim();
    if (!sessionId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Missing sessionId."
      );
    }

    const sessionRef = db
      .collection("users")
      .doc(uid)
      .collection("scholarship_sessions")
      .doc(sessionId);

    await db.runTransaction(async (tx) => {
      const snap = await tx.get(sessionRef);
      if (!snap.exists) {
        throw new functions.https.HttpsError("not-found", "Session not found.");
      }
      const s = snap.data() || {};
      if (s.watchedComplete === true) return;

      const startedAt = s.startedAt;
      const durationSeconds = Number(s.durationSeconds || 0);
      if (startedAt && typeof startedAt.toMillis === "function") {
        const elapsed =
          admin.firestore.Timestamp.now().toMillis() - startedAt.toMillis();
        const minMs = Math.max(10_000, Math.max(0, durationSeconds - 2) * 1000);
        if (elapsed < minMs) {
          throw new functions.https.HttpsError(
            "failed-precondition",
            "Video must be watched completely before continuing."
          );
        }
      }

      tx.set(
        sessionRef,
        {
          watchedComplete: true,
          watchedCompleteAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
    });

    await writeScholarshipAnalytics({
      type: "video_complete",
      uid,
      sessionId,
    });

    return { ok: true };
  }
);

export const scholarshipSubmitVerification = functions.https.onCall(
  async (data, context) => {
    console.log("[Scholarship] scholarshipSubmitVerification context", {
      authUid: context?.auth?.uid || null,
      appId: context?.app?.appId || null,
      hasAuthorizationHeader: !!context?.rawRequest?.headers?.authorization,
      hasAppCheckHeader: !!context?.rawRequest?.headers?.["x-firebase-appcheck"],
    });
    const uid = await requireAuthOrIdToken(data, context);
    const sessionId = String(data?.sessionId || "").trim();
    const answers = data?.answers;
    if (!sessionId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Missing sessionId."
      );
    }
    if (!answers || typeof answers !== "object") {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Missing answers."
      );
    }

    const userRef = db.collection("users").doc(uid);
    const sessionRef = userRef.collection("scholarship_sessions").doc(sessionId);

    const out = await db.runTransaction(async (tx) => {
      const sessionSnap = await tx.get(sessionRef);
      if (!sessionSnap.exists) {
        throw new functions.https.HttpsError("not-found", "Session not found.");
      }
      const session = sessionSnap.data() || {};
      const videoId = String(session.videoId || "");
      if (!videoId) {
        throw new functions.https.HttpsError(
          "failed-precondition",
          "Session is missing videoId."
        );
      }
      if (session.watchedComplete !== true) {
        throw new functions.https.HttpsError(
          "failed-precondition",
          "Video must be completed before verification."
        );
      }

      const attemptsUsed = Number(session.verificationAttempts || 0);
      if (attemptsUsed >= VERIFICATION_MAX_ATTEMPTS) {
        return {
          passed: false,
          attemptsUsed,
          maxAttempts: VERIFICATION_MAX_ATTEMPTS,
          hoursAwarded: null,
          credits: null,
        };
      }

      const videoRef = db.collection("scholarship_videos").doc(videoId);
      const videoSnap = await tx.get(videoRef);
      if (!videoSnap.exists) {
        throw new functions.https.HttpsError("not-found", "Video not found.");
      }
      const video = videoSnap.data() || {};
      const rawQuestions = Array.isArray(video.questions) ? video.questions : [];
      const correctById = {};
      rawQuestions.forEach((q, idx) => {
        const id = String(q?.id || `q${idx + 1}`);
        const correctIndex = Number(q?.correctIndex);
        if (Number.isFinite(correctIndex)) correctById[id] = correctIndex;
      });

      const answerEntries = Object.entries(answers);
      let total = 0;
      let correct = 0;
      for (const [qid, selectedIndex] of answerEntries) {
        if (!(qid in correctById)) continue;
        total += 1;
        if (Number(selectedIndex) === Number(correctById[qid])) {
          correct += 1;
        }
      }

      const score = total === 0 ? 0 : correct / total;
      const passed = score >= VERIFICATION_PASS_THRESHOLD;

      const newAttempts = attemptsUsed + 1;
      tx.set(
        sessionRef,
        {
          verificationAttempts: newAttempts,
          passed: passed || session.passed === true,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      if (!passed) {
        return {
          passed: false,
          attemptsUsed: newAttempts,
          maxAttempts: VERIFICATION_MAX_ATTEMPTS,
          hoursAwarded: null,
          credits: null,
        };
      }

      if (session.awarded === true) {
        return {
          passed: true,
          attemptsUsed: newAttempts,
          maxAttempts: VERIFICATION_MAX_ATTEMPTS,
          hoursAwarded: null,
          credits: null,
        };
      }

      const durationSeconds = Number(video.durationSeconds || session.durationSeconds || 0);
      const hoursAwarded = pickRewardHours(durationSeconds);
      const expiresAt = admin.firestore.Timestamp.fromMillis(
        Date.now() + hoursAwarded * 60 * 60 * 1000
      );

      const creditRef = userRef.collection("scholarship_credits").doc();
      tx.set(creditRef, {
        hoursGranted: hoursAwarded,
        isActive: true,
        awardedAt: admin.firestore.FieldValue.serverTimestamp(),
        expiresAt,
        videoId,
        sessionId,
        advertiserId: video.advertiserId ? String(video.advertiserId) : null,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      tx.set(
        sessionRef,
        { awarded: true, updatedAt: admin.firestore.FieldValue.serverTimestamp() },
        { merge: true }
      );

      return {
        passed: true,
        attemptsUsed: newAttempts,
        maxAttempts: VERIFICATION_MAX_ATTEMPTS,
        hoursAwarded,
        credits: {
          isActive: true,
          expiresAt,
          activeHours: hoursAwarded,
        },
        advertiserId: video.advertiserId ? String(video.advertiserId) : null,
      };
    });

    await writeScholarshipAnalytics({
      type: "verification_submit",
      uid,
      sessionId,
      passed: out.passed,
      attemptsUsed: out.attemptsUsed,
    });

    if (out?.advertiserId) {
      await bumpAdvertiserStats(out.advertiserId, {
        completions: 1,
        passes: out.passed ? 1 : 0,
        fails: out.passed ? 0 : 1,
      });
    }

    return {
      passed: out.passed,
      attemptsUsed: out.attemptsUsed,
      maxAttempts: out.maxAttempts,
      hoursAwarded: out.hoursAwarded ?? null,
      credits: out.credits ?? null,
    };
  }
);

export const scholarshipExpireCreditsDaily = functions.pubsub
  .schedule("every 24 hours")
  .timeZone("Etc/UTC")
  .onRun(async () => {
    const now = admin.firestore.Timestamp.now();
    const usersSnap = await db.collection("users").get();
    let updated = 0;

    for (const u of usersSnap.docs) {
      const creditsSnap = await db
        .collection("users")
        .doc(u.id)
        .collection("scholarship_credits")
        .where("isActive", "==", true)
        .orderBy("expiresAt", "asc")
        .limit(200)
        .get();

      const batch = db.batch();
      let dirty = false;
      for (const c of creditsSnap.docs) {
        const data = c.data() || {};
        const expiresAt = data.expiresAt;
        if (expiresAt && expiresAt.toMillis() <= now.toMillis()) {
          batch.set(
            c.ref,
            {
              isActive: false,
              updatedAt: admin.firestore.FieldValue.serverTimestamp(),
            },
            { merge: true }
          );
          dirty = true;
          updated += 1;
        } else {
          // credits are ordered by expiresAt asc; stop once we hit non-expired.
          break;
        }
      }
      if (dirty) await batch.commit();
    }

    console.log("[Scholarship] Expired credits updated:", updated);
    return null;
  });

export const scholarshipCleanupDailyDocs = functions.pubsub
  .schedule("every 24 hours")
  .timeZone("Etc/UTC")
  .onRun(async () => {
    // Keep only recent daily documents per user to avoid unbounded growth.
    const cutoff = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
    const cutoffKey = yyyyMmDd(cutoff);

    const usersSnap = await db.collection("users").get();
    let deleted = 0;

    for (const u of usersSnap.docs) {
      const dailySnap = await db
        .collection("users")
        .doc(u.id)
        .collection("scholarship_daily")
        .orderBy(admin.firestore.FieldPath.documentId(), "asc")
        .get();

      const batch = db.batch();
      let dirty = false;
      for (const d of dailySnap.docs) {
        if (d.id < cutoffKey) {
          batch.delete(d.ref);
          dirty = true;
          deleted += 1;
        }
      }
      if (dirty) await batch.commit();
    }

    console.log("[Scholarship] Deleted daily docs:", deleted);
    return null;
  });

/* ╭───────────────────────────────────────────────────────────────╮
 * │  Generic notification trigger → push via FCM                  │
 * │  Path: notifications/{notificationId}                         │
 * ╰───────────────────────────────────────────────────────────────╯ */
export const onNotificationCreated = functions.firestore
  .document("notifications/{notificationId}")
  .onCreate(async (snap, context) => {
    const notificationId = context.params.notificationId;
    const notif = snap.data();
    if (!notif) return null;

    const recipientUid = notif.recipientUid;
    if (!recipientUid) {
      console.log("[Notify] Missing recipientUid on", notificationId);
      return null;
    }

    const tokens = await getTokensForUids([recipientUid]);
    if (!tokens.length) {
      console.log("[Notify] No tokens for recipient", recipientUid);
      return null;
    }

    const type = notif.type || "general";
    const title = notif.title || "Notification";
    const body = notif.body || "";
    const data = notif.data || {};

    const dataPayload = {
      type: String(type),
      notificationId,
      recipientUid: String(recipientUid),
    };
    Object.entries(data).forEach(([key, value]) => {
      if (value === undefined || value === null) return;
      dataPayload[`d_${key}`] = String(value);
    });

    if (type === "direct_message") {
      dataPayload["click_action"] = "FLUTTER_NOTIFICATION_CLICK";
    }

    const payload = {
      notification: { title, body },
      data: dataPayload,
    };

    const resp = await admin.messaging().sendEachForMulticast({
      tokens,
      ...payload,
    });

    console.log(
      "[Notify] Sent",
      notificationId,
      "type:",
      type,
      "success:",
      resp.successCount,
      "failure:",
      resp.failureCount
    );

    return null;
  });

/* ─────────────────────────────────────────
 *  🔔 SOS chat message trigger
 *  Path: sober_events/{eventId}/sos_signals/{signalId}/messages/{msgId}
 *
 *  - If message is from SOS sender → notify helpers (checked-in users)
 *  - If message is from helper → notify SOS sender only
 * ───────────────────────────────────────── */
export const onSosChatMessageCreated = functions.firestore
  .document("sober_events/{eventId}/sos_signals/{signalId}/messages/{msgId}")
  .onCreate(async (snap, context) => {
    const { eventId, signalId } = context.params;
    const msg = snap.data();
    if (!msg) {
      console.log("[SOS CHAT] No message data, skipping.");
      return null;
    }

    const fromUid = msg.fromUid;
    const fromName = msg.fromName || "Sober ally";
    const text = msg.text || "sent a message";

    if (!fromUid) {
      console.log("[SOS CHAT] Message without fromUid, skipping notification.");
      return null;
    }

    console.log("[SOS CHAT] New message", {
      eventId,
      signalId,
      fromUid,
      fromName,
      text,
    });

    // 1) Load parent SOS
    const sosSnap = await db
      .collection("sober_events")
      .doc(eventId)
      .collection("sos_signals")
      .doc(signalId)
      .get();

    if (!sosSnap.exists) {
      console.log(
        "[SOS CHAT] Parent SOS not found for",
        JSON.stringify({ eventId, signalId })
      );
      return null;
    }

    const sos = sosSnap.data() || {};
    const sosSenderUid = sos.senderUid;
    const eventName = sos.eventName || "Sober Event";

    if (!sosSenderUid) {
      console.log("[SOS CHAT] SOS has no senderUid, skipping.");
      return null;
    }

    // 2) Decide who to notify
    const targetUids = new Set();

    if (fromUid === sosSenderUid) {
      // Message is from original SOS sender → notify helpers
      console.log("[SOS CHAT] Message from SOS sender, notifying helpers.");

      const checkinsSnap = await db
        .collection("sober_events")
        .doc(eventId)
        .collection("checkins")
        .get();

      checkinsSnap.forEach((docSnap) => {
        const uid = docSnap.id;
        if (uid && uid !== fromUid) {
          targetUids.add(uid);
        }
      });
    } else {
      // Message is from a helper → notify ONLY the SOS sender
      console.log(
        "[SOS CHAT] Message from helper, notifying SOS sender only.",
        { helperUid: fromUid, sosSenderUid }
      );

      if (sosSenderUid !== fromUid) {
        targetUids.add(sosSenderUid);
      }
    }

    if (targetUids.size === 0) {
      console.log("[SOS CHAT] No target users for SOS chat message.");
      return null;
    }

    const targetUidList = [...targetUids];
    console.log("[SOS CHAT] Target UIDs:", targetUidList);

    // 3) Collect tokens for those UIDs
    const tokens = await getTokensForUids(targetUidList);
    // 4) Build payload
    const payload = {
      notification: {
        title: `SOS chat at ${eventName}`,
        body: `${fromName}: ${text}`,
      },
      data: {
        type: "sos_chat",
        eventId,
        signalId,
        fromUid,
        fromName,
        sosLat: String(sos.lat ?? ""),
        sosLng: String(sos.lng ?? ""),
      },
    };

    if (!tokens.length) {
      console.log(
        "No FCM tokens for SOS chat message (still recording in-app notif)."
      );
    } else {
      console.log(`[SOS CHAT] Sending to ${tokens.length} token(s).`);
      const resp = await admin.messaging().sendEachForMulticast({
        tokens,
        ...payload,
      });

      console.log(
        "[SOS CHAT] Notification sent, success:",
        resp.successCount,
        "failure:",
        resp.failureCount
      );
    }

    // Record in-app notification feed entries without re-sending push
    await createNotificationDocs({
      recipientUids: targetUidList,
      type: "sos_chat",
      title: `SOS chat at ${eventName}`,
      body: `${fromName}: ${text}`,
      data: {
        eventId,
        signalId,
        fromUid,
        fromName,
        sosLat: sos.lat ?? "",
        sosLng: sos.lng ?? "",
      },
      sendPush: false,
    });
    return null;
  });

// Basic bearer-token verification using Firebase ID tokens
async function verifyFirebaseUser(req) {
  try {
    const authHeader = req.headers.authorization || "";
    if (!authHeader.startsWith("Bearer ")) {
      return null;
    }
    const token = authHeader.replace("Bearer ", "").trim();
    if (!token) return null;
    const decoded = await admin.auth().verifyIdToken(token);
    return decoded;
  } catch (err) {
    console.log("[Telnyx] Auth verification failed:", err);
    return null;
  }
}

function respondCors(res) {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type, Authorization");
}

function normalizeTelnyxNumber(raw) {
  const str = String(raw || "").trim();
  if (!str) return "";
  const cleaned = str.replace(/[^\d+]/g, "");
  if (!cleaned) return "";

  if (cleaned.startsWith("+")) return cleaned;

  // Common US case: 10 digits => +1XXXXXXXXXX
  if (/^\d{10}$/.test(cleaned)) return `+1${cleaned}`;

  // If it looks like a country-code prefixed number without "+", add it.
  if (/^\d{11,15}$/.test(cleaned)) return `+${cleaned}`;

  return cleaned;
}

async function sendTelnyxRequest(apiKey, path, body) {
  const cleanedKey = String(apiKey || "")
    .trim()
    .replace(/^["']+|["']+$/g, "")
    // Defensive: remove any whitespace/newlines that may have been pasted into secrets.
    .replace(/\s+/g, "");

  if (!cleanedKey) {
    throw new Error("TELNYX_API_KEY not configured");
  }

  const url = `https://api.telnyx.com${path}`;
  const resp = await fetch(url, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${cleanedKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
  });

  const data = await resp.json().catch(() => ({}));
  if (!resp.ok) {
    const msg = data?.errors?.[0]?.detail || JSON.stringify(data);
    throw new Error(`Telnyx error ${resp.status}: ${msg}`);
  }
  return data;
}

export const sendTelnyxEmergencySms = functions
  .runWith({
    timeoutSeconds: 20,
    memory: "256MB",
    secrets: ["TELNYX_API_KEY", "TELNYX_MESSAGING_PROFILE_ID", "TELNYX_FROM_NUMBER"],
  })
  .https.onRequest(async (req, res) => {
    respondCors(res);
    if (req.method === "OPTIONS") {
      return res.status(204).send("");
    }
    if (req.method !== "POST") {
      return res.status(405).json({ error: "Method not allowed" });
    }

    try {
      const decoded = await verifyFirebaseUser(req);
      if (!decoded) {
        return res.status(401).json({ error: "Unauthorized" });
      }

      const apiKey = String(process.env.TELNYX_API_KEY || "");
      const messagingProfileId = String(
        process.env.TELNYX_MESSAGING_PROFILE_ID || ""
      ).trim();
      const fromNumber = String(process.env.TELNYX_FROM_NUMBER || "").trim();

      if (apiKey) {
        // Safe debugging metadata (don't print the key)
        console.log("[Telnyx] API key metadata", {
          startsWithKEY: apiKey.startsWith("KEY"),
          length: apiKey.length,
          hasWhitespace: /\s/.test(apiKey),
        });
      }

      // Also log sanitized metadata used for the outgoing request.
      const cleanedKey = String(apiKey || "")
        .trim()
        .replace(/^["']+|["']+$/g, "")
        .replace(/\s+/g, "");
      console.log("[Telnyx] API key metadata (cleaned)", {
        startsWithKEY: cleanedKey.startsWith("KEY"),
        length: cleanedKey.length,
        hasWhitespace: /\s/.test(cleanedKey),
      });

      if (!messagingProfileId && !fromNumber) {
        return res.status(500).json({
          error:
            "Telnyx SMS not configured (TELNYX_MESSAGING_PROFILE_ID or TELNYX_FROM_NUMBER missing)",
        });
      }

      const { toNumbers, message } = req.body || {};
      const numbersArray = Array.isArray(toNumbers) ? toNumbers : [];
      const sanitized = numbersArray
        .map(normalizeTelnyxNumber)
        .filter((n) => typeof n === "string" && n.length > 0)
        .slice(0, 5);

      if (!message || !sanitized.length) {
        return res.status(400).json({
          error: "Missing message or destination numbers",
        });
      }

      const results = [];
      for (const to of sanitized) {
        try {
          const payload = {
            to,
            text: message,
          };
          if (messagingProfileId) {
            payload.messaging_profile_id = messagingProfileId;
          }
          if (fromNumber) {
            payload.from = fromNumber;
          }
          const data = await sendTelnyxRequest(apiKey, "/v2/messages", payload);
          results.push({ to, status: "sent", telnyxId: data?.data?.id || "" });
        } catch (err) {
          console.log("[Telnyx SMS] Failed for", to, err);
          results.push({ to, status: "failed", error: String(err) });
        }
      }

      const sentCount = results.filter((r) => r.status === "sent").length;
      return res.json({ sent: sentCount, results });
    } catch (err) {
      console.error("[Telnyx SMS] Unexpected error:", err);
      return res.status(500).json({ error: "Internal error" });
    }
  });

export const startTelnyxEmergencyCall = functions
  .runWith({
    timeoutSeconds: 30,
    memory: "256MB",
    secrets: [
      "TELNYX_API_KEY",
      "TELNYX_FROM_NUMBER",
      "TELNYX_CALL_CONTROL_CONNECTION_ID",
      "TELNYX_VOICE_CALLER_ID",
    ],
  })
  .https.onRequest(async (req, res) => {
    respondCors(res);
    if (req.method === "OPTIONS") {
      return res.status(204).send("");
    }
    if (req.method !== "POST") {
      return res.status(405).json({ error: "Method not allowed" });
    }

    try {
      const decoded = await verifyFirebaseUser(req);
      if (!decoded) {
        return res.status(401).json({ error: "Unauthorized" });
      }

      const { toNumbers, message } = req.body || {};
      const numbersArray = Array.isArray(toNumbers) ? toNumbers : [];
      const sanitized = numbersArray
        .map(normalizeTelnyxNumber)
        .filter((n) => typeof n === "string" && n.length > 0)
        .slice(0, 3);

      const apiKey = process.env.TELNYX_API_KEY || "";
      const connectionId = process.env.TELNYX_CALL_CONTROL_CONNECTION_ID || "";
      const callerId =
        process.env.TELNYX_FROM_NUMBER ||
        process.env.TELNYX_VOICE_CALLER_ID ||
        "";

      if (!connectionId || !callerId) {
        return res.status(500).json({
          error: "Telnyx voice not configured (connectionId/callerId missing)",
        });
      }

      if (!sanitized.length) {
        return res.status(400).json({ error: "No destination numbers" });
      }

      const results = [];
      for (const to of sanitized) {
        try {
          const callData = await sendTelnyxRequest(apiKey, "/v2/calls", {
            connection_id: connectionId,
            to,
            from: callerId,
          });

          const callControlId = callData?.data?.call_control_id;
          if (callControlId && message) {
            try {
              await sendTelnyxRequest(
                apiKey,
                `/v2/calls/${callControlId}/actions/speak`,
                {
                  payload: message,
                  language: "en-US",
                  voice: "female",
                  ssml: false,
                }
              );
            } catch (speakErr) {
              console.log("[Telnyx Voice] Speak action failed", speakErr);
            }
          }

          results.push({
            to,
            status: "initiated",
            callControlId: callControlId || "",
          });
        } catch (err) {
          console.log("[Telnyx Voice] Failed for", to, err);
          results.push({ to, status: "failed", error: String(err) });
        }
      }

      const started = results.filter((r) => r.status === "initiated").length;
      return res.json({ started, results });
    } catch (err) {
      console.error("[Telnyx Voice] Unexpected error:", err);
      return res.status(500).json({ error: "Internal error" });
    }
  });

/* ─────────────────────────────────────────
 *  Grok API proxy — avoids CORS on web
 *  POST body: { endpoint: '/chat/completions'|'/embeddings'|'/models', body: {...} }
 *  Requires: Firebase ID token in Authorization header
 * ───────────────────────────────────────── */
const GROK_ALLOWED_ENDPOINTS = ["/chat/completions", "/embeddings", "/models"];

export const grokproxy = functions
  .runWith({ timeoutSeconds: 60, memory: "256MB", minInstances: 1 })
  .https.onRequest(async (req, res) => {
    respondCors(res);
    if (req.method === "OPTIONS") return res.status(204).send("");
    if (req.method !== "POST")
      return res.status(405).json({ error: "Method not allowed" });

    const decoded = await verifyFirebaseUser(req);
    if (!decoded) return res.status(401).json({ error: "Unauthorized" });

    const { endpoint, body } = req.body || {};
    if (!endpoint) return res.status(400).json({ error: "Missing endpoint" });

    // GCP Text-to-Speech route — uses GCP_API_KEY server-side
    if (endpoint === "/gcp/tts") {
      const gcpKey = process.env.GCP_API_KEY;
      if (!gcpKey)
        return res.status(500).json({ error: "GCP_API_KEY not configured" });
      const upstream = await fetch(
        `https://texttospeech.googleapis.com/v1/text:synthesize?key=${gcpKey}`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(body || {}),
        }
      );
      const data = await upstream.json().catch(() => ({}));
      return res.status(upstream.status).json(data);
    }

    const apiKey = process.env.GROK_API_KEY;
    if (!apiKey)
      return res.status(500).json({ error: "GROK_API_KEY not configured" });

    if (!GROK_ALLOWED_ENDPOINTS.includes(endpoint))
      return res.status(400).json({ error: "Invalid or missing endpoint" });

    const url = `https://api.x.ai/v1${endpoint}`;
    const isGet = endpoint === "/models" && !body;

    const upstream = await fetch(url, {
      method: isGet ? "GET" : "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      ...(isGet ? {} : { body: JSON.stringify(body || {}) }),
    });

    const data = await upstream.json().catch(() => ({}));
    return res.status(upstream.status).json(data);
  });

/* ─────────────────────────────────────────
 *  Realtime Token endpoint — returns credentials for Grok Realtime API
 * ───────────────────────────────────────── */
export const realtimeToken = functions
  .runWith({ timeoutSeconds: 30, memory: "256MB" })
  .https.onCall(async (data, context) => {
    const apiKey = process.env.GROK_API_KEY;
    if (!apiKey) {
      throw new functions.https.HttpsError(
        "internal",
        "GROK_API_KEY not configured on server"
      );
    }

    // Call x.ai realtime token endpoint
    const url = "https://api.x.ai/v1/realtime/token";
    const response = await fetch(url, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
    });

    if (!response.ok) {
      const errorText = await response.text().catch(() => "");
      functions.logger.error("[realtimeToken] x.ai API error", {
        status: response.status,
        error: errorText,
      });
      throw new functions.https.HttpsError(
        "internal",
        `Failed to get realtime token: ${response.status}`
      );
    }

    const result = await response.json().catch(() => ({}));
    return {
      endpoint: result.endpoint || "wss://api.x.ai/v1/realtime",
      token: result.token || "",
      beta: "realtime=v1",
    };
  });

export const gcpTtsProxy = functions
  .runWith({ timeoutSeconds: 30, memory: "256MB" })
  .https.onRequest(async (req, res) => {
    respondCors(res);
    if (req.method === "OPTIONS") return res.status(204).send("");
    if (req.method !== "POST")
      return res.status(405).json({ error: "Method not allowed" });

    const decoded = await verifyFirebaseUser(req);
    if (!decoded) return res.status(401).json({ error: "Unauthorized" });

    const apiKey = process.env.GCP_API_KEY;
    if (!apiKey)
      return res.status(500).json({ error: "GCP_API_KEY not configured" });

    const upstream = await fetch(
      `https://texttospeech.googleapis.com/v1/text:synthesize?key=${apiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(req.body),
      }
    );

    const data = await upstream.json().catch(() => ({}));
    return res.status(upstream.status).json(data);
  });

// ════════════════════════════════════════════════════════════════════════════
// PHASE 4 — INTELLIGENCE LAYER
// ════════════════════════════════════════════════════════════════════════════

const _signatureService = new PreRelapseSignatureService();
const _hotZoneService = new HotZoneService();
const _patternService = new CrossUserPatternService();
const _bqPipeline = new BigQueryPipeline();

function _hashUid(uid) {
  const salt = process.env.UID_HASH_SALT || "sobersynq_salt_v1";
  return crypto.createHash("sha256").update(uid + salt).digest("hex");
}

// Personal check-in messages from Celion — warm, conversational, not system alerts.
const _celionHighMessages = [
  "Hey — I've been thinking about you. How are you doing right now?",
  "This is your check-in. I'm here whenever you're ready to talk.",
  "Hey, no pressure. Just wanted you to know I'm around if you need me.",
  "I noticed you've been having a tough few days. Talk to me?",
  "You don't have to carry this alone. I'm right here.",
];

async function _sendCelionCheckinNotification(uid) {
  const userRef = admin.firestore().collection("users").doc(uid);
  const userDoc = await userRef.get();
  const data = userDoc.data() || {};

  // ── Deduplication: one notification per relapse peak ────────────────────────
  if (data.celionHighRiskActive === true) return;

  // ── Collect all FCM tokens (single + multi-device map) ──────────────────────
  const tokens = [];
  if (typeof data.fcmToken === "string" && data.fcmToken.length > 0) {
    tokens.push(data.fcmToken);
  }
  const tokenMap = data.fcmTokens || {};
  Object.values(tokenMap).forEach((t) => {
    if (typeof t === "string" && t.length > 0 && !tokens.includes(t)) tokens.push(t);
  });
  if (tokens.length === 0) return;

  // ── Rotating message index (0 → 1 → 2 → 3 → 4 → 0 …) ─────────────────────
  const idx = typeof data.celionMsgIndex === "number" ? data.celionMsgIndex : 0;
  const body = _celionHighMessages[idx % _celionHighMessages.length];

  await userRef.update({
    celionHighRiskActive: true,
    celionMsgIndex: (idx + 1) % _celionHighMessages.length,
  });

  await admin.messaging().sendEachForMulticast({
    tokens,
    notification: { title: "Celion", body },
    data: { type: "celion_checkin", navigateTo: "/celion-chat" },
    android: { priority: "high", notification: { channelId: "celion_checkin", sound: "default" } },
    apns: { payload: { aps: { sound: "default", "interruption-level": "time-sensitive" } } },
  });
}

// ── TRIGGER: User reports a relapse ──────────────────────────────────────────
export const onRelapseReported = functions
  .runWith({ timeoutSeconds: 120, memory: "512MB" })
  .firestore.document("users/{uid}/relapseReports/{reportId}")
  .onCreate(async (snap, context) => {
    const { uid } = context.params;
    const data = snap.data();
    if (!data) return;

    const hashedUid = _hashUid(uid);
    const relapseTimestamp = data.timestamp ? new Date(data.timestamp) : new Date();

    try {
      await _signatureService.processRelapseEvent(hashedUid, uid, relapseTimestamp);

      if (data.lat != null && data.lng != null) {
        await _hotZoneService.logRelapseProximityEvent(hashedUid, data.lat, data.lng, relapseTimestamp);
      }

      await admin.firestore().collection("users").doc(uid).update({
        lastRelapseProcessed: new Date().toISOString(),
        postRelapseMode: true,
      });

      await _writeAuditLog({
        action: "PHI_CREATED",
        hashedUid,
        resource: `users/${uid}/relapseReports/${context.params.reportId}`,
        metadata: { trigger: "onRelapseReported" },
      });

      functions.logger.info(`[Phase4] Relapse processed for hashed uid: ${hashedUid}`);
    } catch (err) {
      functions.logger.error("[Phase4] Relapse processing failed:", err);
    }
  });

// ── TRIGGER: New signal event — check for intervention ───────────────────────
export const onSignalEventCreated = functions
  .runWith({ timeoutSeconds: 60, memory: "256MB" })
  .firestore.document("users/{uid}/signals/{signalId}")
  .onCreate(async (snap, context) => {
    const { uid } = context.params;
    const event = snap.data();
    if (!event || event.severity !== "severe") return;

    try {
      const recentSnap = await admin.firestore()
        .collection("users").doc(uid).collection("signals")
        .where("timestamp", ">=", new Date(Date.now() - 7 * 86400000).toISOString())
        .get();

      const events = recentSnap.docs.map((d) => d.data());
      const riskScore = await _signatureService.scoreUserWithLearnedModel(events);

      const today = new Date().toISOString().substring(0, 10);
      const hashedUid = _hashUid(uid);
      await admin.firestore().collection("users").doc(uid).collection("riskScores").doc(today)
        .set({ score: riskScore, updatedAt: new Date().toISOString() }, { merge: true });

      await _writeAuditLog({
        action: "PHI_ACCESSED",
        hashedUid,
        resource: `users/${uid}/signals/${context.params.signalId}`,
        metadata: {
          trigger: "onSignalEventCreated",
          riskBand: riskScore >= 8.0 ? "high" : riskScore >= 6.0 ? "moderate" : "low",
        },
      });

      if (riskScore >= 8.0) {
        await _sendCelionCheckinNotification(uid);
      } else {
        // Score below high threshold — reset peak guard so the next crossing
        // fires a fresh notification.
        await admin.firestore().collection("users").doc(uid)
          .update({ celionHighRiskActive: false }).catch(() => {});
      }
    } catch (err) {
      functions.logger.error("[Phase4] Signal event processing failed:", err);
    }
  });

// ── CALLABLE: Log auth event (sign-in / sign-out) ────────────────────────────
// Called by the mobile app after Firebase Auth confirms the auth state change.
// This is the server-side audit record — the mobile side never touches auditLogs directly.
export const logAuthEvent = functions
  .runWith({ timeoutSeconds: 10, memory: "128MB" })
  .https.onCall(async (data, context) => {
    if (!context.auth) throw new functions.https.HttpsError("unauthenticated", "Authentication required");

    const allowed = ["AUTH_SIGN_IN", "AUTH_SIGN_OUT", "AUTH_SESSION_TIMEOUT"];
    const action = data?.action;
    if (!allowed.includes(action)) {
      throw new functions.https.HttpsError("invalid-argument", `Unknown action: ${action}`);
    }

    const hashedUid = _hashUid(context.auth.uid);
    await _writeAuditLog({
      action,
      hashedUid,
      resource: "auth",
      metadata: { provider: data?.provider ?? "unknown" },
    });

    return { ok: true };
  });

// ── CALLABLE: Check nearby hot zones ─────────────────────────────────────────
export const checkNearbyHotZones = functions
  .runWith({ timeoutSeconds: 30, memory: "256MB" })
  .https.onCall(async (data, context) => {
    if (!context.auth) throw new functions.https.HttpsError("unauthenticated", "Authentication required");

    const { lat, lng } = data || {};
    if (typeof lat !== "number" || typeof lng !== "number") {
      throw new functions.https.HttpsError("invalid-argument", "lat and lng required");
    }

    const nearbyZones = await _hotZoneService.getNearbyHotZones(lat, lng, 0.5);
    const hashedUid = _hashUid(context.auth.uid);
    if (nearbyZones.length > 0) {
      await _hotZoneService.logProximityVisit(hashedUid, lat, lng);
    }

    return {
      inHotZone: nearbyZones.length > 0,
      zoneCount: nearbyZones.length,
      highestCorrelation: nearbyZones[0]?.relapseCorrScore ?? 0,
    };
  });

// ── CALLABLE: Enhanced risk score ─────────────────────────────────────────────
export const getEnhancedRiskScore = functions
  .runWith({ timeoutSeconds: 30, memory: "256MB" })
  .https.onCall(async (_data, context) => {
    if (!context.auth) throw new functions.https.HttpsError("unauthenticated", "Authentication required");

    const uid = context.auth.uid;
    try {
      const snap = await admin.firestore()
        .collection("users").doc(uid).collection("signals")
        .where("timestamp", ">=", new Date(Date.now() - 7 * 86400000).toISOString())
        .orderBy("timestamp", "desc")
        .limit(100)
        .get();

      const events = snap.docs.map((d) => d.data());
      const score = await _signatureService.scoreUserWithLearnedModel(events);

      const patternsSnap = await admin.firestore().collection("patternModels").get();
      const activePatterns = patternsSnap.docs
        .map((d) => ({ id: d.id, ...d.data() }))
        .filter((p) => p.riskMultiplier && p.riskMultiplier > 1.0);

      return { riskScore: score, modelVersion: "learned_v1", activePatternCount: activePatterns.length, timestamp: new Date().toISOString() };
    } catch (err) {
      functions.logger.error("[Phase4] Enhanced risk score failed:", err);
      return { riskScore: 0, modelVersion: "fallback", activePatternCount: 0 };
    }
  });

// ── SCHEDULED: Daily BigQuery export (2 AM UTC) ───────────────────────────────
export const dailyBigQueryExport = functions
  .runWith({ timeoutSeconds: 540, memory: "1GB" })
  .pubsub.schedule("0 2 * * *").timeZone("UTC")
  .onRun(async () => {
    try {
      await BigQueryPipeline.initializeTables();
      const result = await _bqPipeline.exportYesterdaysEvents();
      functions.logger.info("[Phase4] Daily BQ export:", result);
    } catch (err) {
      functions.logger.error("[Phase4] Daily BQ export failed:", err);
    }
  });

// ── SCHEDULED: Daily signature rebuild (4 AM UTC) ─────────────────────────────
export const dailySignatureRebuild = functions
  .runWith({ timeoutSeconds: 300, memory: "512MB" })
  .pubsub.schedule("0 4 * * *").timeZone("UTC")
  .onRun(async () => {
    try {
      await _signatureService.updateSignatureModel();
      functions.logger.info("[Phase4] Signature rebuild complete");
    } catch (err) {
      functions.logger.error("[Phase4] Signature rebuild failed:", err);
    }
  });

// ── SCHEDULED: Weekly pattern analysis (Sunday 3 AM UTC) ─────────────────────
export const weeklyPatternAnalysis = functions
  .runWith({ timeoutSeconds: 540, memory: "1GB" })
  .pubsub.schedule("0 3 * * 0").timeZone("UTC")
  .onRun(async () => {
    try {
      await _patternService.runWeeklyAnalysis();
      functions.logger.info("[Phase4] Weekly pattern analysis complete");
    } catch (err) {
      functions.logger.error("[Phase4] Weekly pattern analysis failed:", err);
    }
  });

// ── SCHEDULED: Monthly hot zone pruning (1st of month 4 AM UTC) ──────────────
export const monthlyHotZonePruning = functions
  .runWith({ timeoutSeconds: 120, memory: "256MB" })
  .pubsub.schedule("0 4 1 * *").timeZone("UTC")
  .onRun(async () => {
    try {
      await _hotZoneService.pruneStaleZones();
      functions.logger.info("[Phase4] Hot zone pruning complete");
    } catch (err) {
      functions.logger.error("[Phase4] Hot zone pruning failed:", err);
    }
  });
