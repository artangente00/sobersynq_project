package com.sober.synq.safeguard

import android.content.Context

object SafeGuardPrefs {
  private const val PREFS = "safeguard_prefs_v1"
  private const val KEY_ENABLED = "enabled"
  private const val KEY_BLOCKED_PACKAGES = "blocked_packages_csv"

  fun isEnabled(context: Context): Boolean {
    return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
      .getBoolean(KEY_ENABLED, false)
  }

  fun setEnabled(context: Context, enabled: Boolean) {
    context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
      .putBoolean(KEY_ENABLED, enabled)
      .apply()
  }

  fun setBlockedPackages(context: Context, packages: List<String>) {
    val csv = packages
      .map { it.trim() }
      .filter { it.isNotEmpty() }
      .distinct()
      .joinToString(",")
    context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
      .putString(KEY_BLOCKED_PACKAGES, csv)
      .apply()
  }

  fun getBlockedPackages(context: Context): Set<String> {
    val csv = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
      .getString(KEY_BLOCKED_PACKAGES, "") ?: ""
    if (csv.isBlank()) return emptySet()
    return csv.split(",")
      .map { it.trim() }
      .filter { it.isNotEmpty() }
      .toSet()
  }
}

