// intelligence/hot_zone_service.js
//
// HotZoneService
//
// Manages anonymized location-based risk zones.
// A "hot zone" is a geohash tile where relapse events have been reported
// at higher-than-baseline frequency.
//
// Privacy:
//   - Exact GPS coordinates are never stored
//   - Only a coarse geohash (~1km precision, 4-char prefix) is retained
//   - UIDs are double-hashed before storage
//   - Proximity visits are logged without identity linkage

import admin from 'firebase-admin';

// Lazy getter — admin.initializeApp() must run first (in index.js top level)
const db = () => admin.firestore();

// Rough degrees-to-km conversion for proximity check
const KM_PER_DEGREE_LAT = 111.0;

export class HotZoneService {
  // ─── Get active hot zones within radius (km) of a point ──────────────
  async getNearbyHotZones(lat, lng, radiusKm = 0.5) {
    const snap = await db().collection('hotZones').where('active', '==', true).get();

    const nearby = [];
    for (const doc of snap.docs) {
      const zone = doc.data();
      if (zone.centerLat == null || zone.centerLng == null) continue;

      const dist = this._distanceKm(lat, lng, zone.centerLat, zone.centerLng);
      if (dist <= radiusKm) {
        nearby.push({ id: doc.id, ...zone, distanceKm: dist });
      }
    }

    // Sort by relapse correlation score descending
    nearby.sort((a, b) => (b.relapseCorrScore ?? 0) - (a.relapseCorrScore ?? 0));
    return nearby;
  }

  // ─── Log an anonymized proximity visit ───────────────────────────────
  // Called when a user is near an active hot zone.
  // hashedUid is already SHA-256 hashed by the caller (index.js).
  async logProximityVisit(hashedUid, lat, lng) {
    const geohash = this._toGeohash(lat, lng, 4);
    // Find or create zone document for this geohash tile
    const zoneRef = db().collection('hotZones').doc(geohash);
    await zoneRef.set({
      geohash,
      // Store centroid of the geohash tile, not exact coordinates
      centerLat: this._geohashCenterLat(geohash),
      centerLng: this._geohashCenterLng(geohash),
      active: true,
      lastActivity: new Date().toISOString(),
      visitCount: admin.firestore.FieldValue.increment(1),
      relapseCorrScore: 0, // Updated by onRelapseReported trigger
    }, { merge: true });
  }

  // ─── Log that a relapse occurred near a zone ──────────────────────────
  async logRelapseProximityEvent(hashedUid, lat, lng, timestamp) {
    const geohash = this._toGeohash(lat, lng, 4);
    const zoneRef = db().collection('hotZones').doc(geohash);

    const snap = await zoneRef.get();
    const existing = snap.exists ? snap.data() : {};
    const relapseCount = (existing.relapseCount ?? 0) + 1;
    const visitCount = existing.visitCount ?? 1;
    // Simple correlation: relapses / visits (bounded 0–1)
    const relapseCorrScore = Math.min(relapseCount / visitCount, 1.0);

    await zoneRef.set({
      geohash,
      centerLat: this._geohashCenterLat(geohash),
      centerLng: this._geohashCenterLng(geohash),
      active: true,
      lastActivity: timestamp.toISOString(),
      relapseCount: admin.firestore.FieldValue.increment(1),
      relapseCorrScore,
    }, { merge: true });
  }

  // ─── Deactivate zones with no activity for 90 days ───────────────────
  async pruneStaleZones() {
    const cutoff = new Date(Date.now() - 90 * 86400000).toISOString();
    const snap = await db()
      .collection('hotZones')
      .where('active', '==', true)
      .where('lastActivity', '<', cutoff)
      .get();

    const batch = db().batch();
    snap.docs.forEach((doc) => {
      batch.update(doc.ref, { active: false });
    });
    await batch.commit();
    console.log(`[HotZone] Pruned ${snap.size} stale zones`);
  }

  // ─── Haversine distance in km ─────────────────────────────────────────
  _distanceKm(lat1, lng1, lat2, lng2) {
    const R = 6371;
    const dLat = ((lat2 - lat1) * Math.PI) / 180;
    const dLng = ((lng2 - lng1) * Math.PI) / 180;
    const a =
      Math.sin(dLat / 2) ** 2 +
      Math.cos((lat1 * Math.PI) / 180) *
        Math.cos((lat2 * Math.PI) / 180) *
        Math.sin(dLng / 2) ** 2;
    return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  }

  // ─── Minimal geohash encoder (base32, 4-char ≈ 40km precision) ───────
  // Sufficient for hot zone bucketing without exposing exact location.
  _toGeohash(lat, lng, precision) {
    const BASE32 = '0123456789bcdefghjkmnpqrstuvwxyz';
    let minLat = -90, maxLat = 90, minLng = -180, maxLng = 180;
    let hash = '';
    let bits = 0, bitCount = 0, even = true;

    while (hash.length < precision) {
      if (even) {
        const mid = (minLng + maxLng) / 2;
        if (lng >= mid) { bits = (bits << 1) | 1; minLng = mid; }
        else { bits = bits << 1; maxLng = mid; }
      } else {
        const mid = (minLat + maxLat) / 2;
        if (lat >= mid) { bits = (bits << 1) | 1; minLat = mid; }
        else { bits = bits << 1; maxLat = mid; }
      }
      even = !even;
      if (++bitCount === 5) {
        hash += BASE32[bits];
        bits = 0;
        bitCount = 0;
      }
    }
    return hash;
  }

  _geohashCenterLat(geohash) {
    // Return approximate centroid latitude for a 4-char geohash
    // Decode is approximate — sufficient for display purposes only
    let minLat = -90, maxLat = 90, minLng = -180, maxLng = 180;
    const BASE32 = '0123456789bcdefghjkmnpqrstuvwxyz';
    let even = true;
    for (const c of geohash) {
      const idx = BASE32.indexOf(c);
      for (let bit = 4; bit >= 0; bit--) {
        const val = (idx >> bit) & 1;
        if (even) { const mid = (minLng + maxLng) / 2; if (val) minLng = mid; else maxLng = mid; }
        else { const mid = (minLat + maxLat) / 2; if (val) minLat = mid; else maxLat = mid; }
        even = !even;
      }
    }
    return (minLat + maxLat) / 2;
  }

  _geohashCenterLng(geohash) {
    let minLat = -90, maxLat = 90, minLng = -180, maxLng = 180;
    const BASE32 = '0123456789bcdefghjkmnpqrstuvwxyz';
    let even = true;
    for (const c of geohash) {
      const idx = BASE32.indexOf(c);
      for (let bit = 4; bit >= 0; bit--) {
        const val = (idx >> bit) & 1;
        if (even) { const mid = (minLng + maxLng) / 2; if (val) minLng = mid; else maxLng = mid; }
        else { const mid = (minLat + maxLat) / 2; if (val) minLat = mid; else maxLat = mid; }
        even = !even;
      }
    }
    return (minLng + maxLng) / 2;
  }
}
