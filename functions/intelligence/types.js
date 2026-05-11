// intelligence/types.js
//
// Shared constants for Phase 4 intelligence pipeline.
// Mirrors the TypeScript types from the reference design.

export const SignalType = {
  SLEEP_DISRUPTION: 'sleep_disruption',
  MOOD_DECLINE: 'mood_decline',
  SOCIAL_WITHDRAWAL: 'social_withdrawal',
  CRAVING_SPIKE: 'craving_spike',
  MISSED_MEETING: 'missed_meeting',
  STRESS_SPIKE: 'stress_spike',
  APP_DISENGAGEMENT: 'app_disengagement',
};

// Clinical base weights — Bayesian prior
export const SIGNAL_WEIGHTS = {
  sleep_disruption: 1.8,
  mood_decline: 2.1,
  social_withdrawal: 1.6,
  craving_spike: 2.8,
  missed_meeting: 1.4,
  stress_spike: 1.9,
  app_disengagement: 1.3,
};

// Severity multipliers
export const SEVERITY_WEIGHTS = {
  low: 0.5,
  medium: 1.0,
  high: 1.5,
};
