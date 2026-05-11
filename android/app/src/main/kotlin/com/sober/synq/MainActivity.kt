package com.sober.synq

import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.telecom.TelecomManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.sober.synq.safeguard.SafeGuardPrefs
import com.sober.synq.safeguard.SafeGuardGuardianForegroundService

class MainActivity : FlutterActivity() {
  private val channelName = "celion/passive_voice_monitoring"
  private val safeguardChannelName = "soberSynq/safeguard_android"

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "start" -> {
            val phrases = call.argument<List<String>>("triggerPhrases")
            startPassiveMonitoringService(phrases)
            result.success(true)
          }
          "stop" -> {
            stopPassiveMonitoringService()
            result.success(true)
          }
          else -> result.notImplemented()
        }
      }

    // ── Dialer channel — targets the default phone app to skip the chooser ──
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "celion/dialer")
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "dial" -> {
            val number = call.argument<String>("number")
            if (number.isNullOrEmpty()) {
              result.error("INVALID_ARG", "Phone number is required.", null)
              return@setMethodCallHandler
            }
            try {
              val uri = Uri.parse("tel:${Uri.encode(number)}")
              val intent = Intent(Intent.ACTION_DIAL, uri).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
              }
              // Set the package to the default dialer so Android skips the chooser.
              if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                val telecom = getSystemService(TELECOM_SERVICE) as? TelecomManager
                val defaultPkg = telecom?.defaultDialerPackage
                if (!defaultPkg.isNullOrEmpty()) {
                  intent.setPackage(defaultPkg)
                }
              }
              startActivity(intent)
              result.success(true)
            } catch (t: Throwable) {
              result.error("DIAL_FAILED", "Could not open dialer: ${t.message}", null)
            }
          }
          else -> result.notImplemented()
        }
      }

    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, safeguardChannelName)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "openAccessibilitySettings" -> {
            try {
              // Try opening this service's detail page first (Android 11+), then fallback.
              var opened = false
              try {
                val expectedClass =
                  "${applicationContext.packageName}.safeguard.SafeGuardAccessibilityService"
                val expected = ComponentName(
                  applicationContext.packageName,
                  expectedClass,
                ).flattenToString()
                val detailsIntent = Intent("android.settings.ACCESSIBILITY_DETAILS_SETTINGS")
                  .putExtra("android.intent.extra.COMPONENT_NAME", expected)
                  .setData(Uri.parse("package:$packageName"))
                  .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(detailsIntent)
                opened = true
              } catch (_: Throwable) {
              }

              if (!opened) {
                startActivity(
                  Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
              }
              result.success(true)
            } catch (t: Throwable) {
              result.error("SETTINGS_FAILED", "Could not open accessibility settings.", t.toString())
            }
          }
          "openPrivateDnsSettings" -> {
            try {
              val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                // Some compileSdk versions don't expose Settings.ACTION_PRIVATE_DNS_SETTINGS as a constant.
                Intent("android.settings.PRIVATE_DNS_SETTINGS")
              } else {
                Intent(Settings.ACTION_SETTINGS)
              }
              startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
              result.success(true)
            } catch (t: Throwable) {
              result.error("SETTINGS_FAILED", "Could not open Private DNS settings.", t.toString())
            }
          }
          "isAccessibilityEnabled" -> {
            result.success(isSafeGuardAccessibilityEnabled())
          }
          "setEnabled" -> {
            val enabled = call.argument<Boolean>("enabled") ?: false
            SafeGuardPrefs.setEnabled(applicationContext, enabled)
            if (enabled) {
              SafeGuardGuardianForegroundService.start(applicationContext)
            } else {
              SafeGuardGuardianForegroundService.stop(applicationContext)
            }
            result.success(true)
          }
          "setBlockedPackages" -> {
            val list = call.argument<List<String>>("packages") ?: emptyList()
            SafeGuardPrefs.setBlockedPackages(applicationContext, list)
            result.success(true)
          }
          "setAdultDnsVpnEnabled" -> {
            // Placeholder: app-level DNS/VPN filter integration can be added later.
            result.success(true)
          }
          else -> result.notImplemented()
        }
      }
  }

  private fun startPassiveMonitoringService(triggerPhrases: List<String>?) {
    val intent = Intent(this, PassiveVoiceMonitoringForegroundService::class.java).apply {
      action = PassiveVoiceMonitoringForegroundService.ACTION_START
      if (triggerPhrases != null && triggerPhrases.isNotEmpty()) {
        putStringArrayListExtra(
          "trigger_phrases",
          ArrayList(triggerPhrases),
        )
      }
    }

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      ContextCompat.startForegroundService(this, intent)
    } else {
      startService(intent)
    }
  }

  private fun stopPassiveMonitoringService() {
    val intent = Intent(this, PassiveVoiceMonitoringForegroundService::class.java).apply {
      action = PassiveVoiceMonitoringForegroundService.ACTION_STOP
    }
    try {
      startService(intent)
    } catch (_: Throwable) {
    }
    try {
      stopService(Intent(this, PassiveVoiceMonitoringForegroundService::class.java))
    } catch (_: Throwable) {
    }
  }

  private fun isSafeGuardAccessibilityEnabled(): Boolean {
    return try {
      val enabled = Settings.Secure.getInt(contentResolver, Settings.Secure.ACCESSIBILITY_ENABLED, 0) == 1
      if (!enabled) return false

      val pkg = applicationContext.packageName
      val expectedClass = "$pkg.safeguard.SafeGuardAccessibilityService"

      val services = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: ""
      services
        .split(":")
        .map { it.trim() }
        .any { raw ->
          if (raw.isEmpty()) return@any false
          val component = ComponentName.unflattenFromString(raw)
          if (component != null) {
            val className = if (component.className.startsWith(".")) {
              component.packageName + component.className
            } else {
              component.className
            }
            component.packageName.equals(pkg, ignoreCase = true) &&
              className.equals(expectedClass, ignoreCase = true)
          } else {
            // Fallback for unexpected OEM formatting.
            raw.equals("$pkg/$expectedClass", ignoreCase = true) ||
              raw.equals("$pkg/.safeguard.SafeGuardAccessibilityService", ignoreCase = true)
          }
        }
    } catch (_: Throwable) {
      false
    }
  }
}
