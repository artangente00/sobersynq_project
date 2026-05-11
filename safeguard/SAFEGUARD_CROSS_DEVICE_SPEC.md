# SafeGuard Mode: Cross-Device Implementation Guide
## Technical Specification for Ana & Development Team

**Document Version**: 2.0 - Cross-Device Edition  
**Last Updated**: January 28, 2026  
**Author**: SOBERSYNQ Development Team  
**Target Audience**: iOS/Android Developers, Backend Engineers

---

## Table of Contents
1. [Executive Summary](#executive-summary)
2. [Cross-Device Architecture](#cross-device-architecture)
3. [iOS Implementation (Apple Ecosystem)](#ios-implementation)
4. [Android Implementation (Google Ecosystem)](#android-implementation)
5. [Backend Synchronization System](#backend-synchronization)
6. [User Consent & Privacy](#user-consent-privacy)
7. [API Specifications](#api-specifications)
8. [Implementation Roadmap](#implementation-roadmap)
9. [Code Examples](#code-examples)
10. [Testing & QA](#testing-qa)

---

## Executive Summary

SafeGuard Mode enables users to voluntarily restrict access to adult content, dating apps, and other triggering content across ALL their linked devices (iPhone, iPad, Mac, Android phone, Android tablet) with a single toggle. This document outlines the technical approach using:

- **Apple**: Family Sharing + Screen Time API + iCloud Sync
- **Android**: Family Link + Digital Wellbeing + Google Account Sync
- **Backend**: Central configuration server with push notification sync

### Key Requirements
✅ **Cross-Device Sync**: Restrictions apply to all logged-in devices within 30 seconds  
✅ **User Consent**: Explicit opt-in with clear explanation of restrictions  
✅ **Reversible**: User or Accountability Partner can disable (with proper authorization)  
✅ **Secure**: Third-party (Accountability Partner) controls the override passcode  
✅ **Seamless**: Native OS integration for maximum effectiveness  

---

## Cross-Device Architecture

### High-Level Flow

```
┌─────────────────────────────────────────────────────────────┐
│                    SOBERSYNQ Backend                         │
│  ┌────────────────────────────────────────────────────┐     │
│  │         SafeGuard Configuration Service            │     │
│  │  • User settings storage                           │     │
│  │  • Device registry                                 │     │
│  │  • Sync coordination                               │     │
│  │  • Push notification management                    │     │
│  └────────────────────────────────────────────────────┘     │
│                           │                                  │
│         ┌─────────────────┼─────────────────┐               │
│         │                 │                 │               │
└─────────┼─────────────────┼─────────────────┼───────────────┘
          │                 │                 │
    ┌─────▼─────┐     ┌────▼────┐      ┌────▼─────┐
    │  Apple     │     │ Google  │      │  Web     │
    │  Push      │     │  Cloud  │      │  Push    │
    │  (APNs)    │     │  (FCM)  │      │  (PWA)   │
    └─────┬─────┘     └────┬────┘      └────┬─────┘
          │                │                 │
    ┌─────▼─────────────────▼─────────────────▼────┐
    │            User's Devices                     │
    │  ┌────────┐  ┌────────┐  ┌────────┐         │
    │  │ iPhone │  │  iPad  │  │Android │         │
    │  │        │  │        │  │ Phone  │         │
    │  └────────┘  └────────┘  └────────┘         │
    │                                               │
    │  Each device applies restrictions locally    │
    │  via native Screen Time / Digital Wellbeing  │
    └───────────────────────────────────────────────┘
```

### Core Components

1. **Device Registration Service**
   - Tracks all devices linked to user account
   - Stores device capabilities (iOS version, Android API level)
   - Maintains device status (active, inactive, pending sync)

2. **Configuration Sync Engine**
   - Distributes SafeGuard settings to all devices
   - Handles conflict resolution (last-write-wins)
   - Queues updates for offline devices

3. **Push Notification System**
   - APNs for iOS/iPadOS/macOS devices
   - FCM for Android devices
   - Silent push for instant sync triggers

4. **Accountability Partner Portal**
   - Web/mobile interface for partners
   - Real-time view of all user devices
   - Remote configuration updates

---

## iOS Implementation (Apple Ecosystem)

### Overview

Apple provides robust device management through:
- **Screen Time API** (iOS 13.4+, iPadOS 13.4+, macOS 11+)
- **Family Sharing** for cross-device management
- **Managed Configurations** for enterprise-level restrictions
- **iCloud Sync** for settings distribution

### Technical Approach

#### Option 1: Family Sharing + Screen Time (Recommended for Consumer App)

**Architecture:**
```
User Account (Parent)
    │
    ├─ iPhone (Child Device)
    ├─ iPad (Child Device)
    └─ Mac (Child Device)
    
Accountability Partner has "Guardian" access
```

**Implementation Steps:**

1. **Create Family Sharing Setup**
```swift
import FamilyControls
import AuthenticationServices

class SafeGuardManager: ObservableObject {
    private let authCenter = AuthorizationCenter.shared
    private let center = FamilyActivityCenter.shared
    
    // Step 1: Request authorization to manage Screen Time
    func requestFamilyControlsAuthorization() async throws {
        do {
            try await authCenter.requestAuthorization(for: .individual)
            print("✅ Authorization granted for Screen Time management")
        } catch {
            throw SafeGuardError.authorizationDenied
        }
    }
    
    // Step 2: Set up managed configuration
    func setupCrossDeviceRestrictions() async throws {
        // This will sync via iCloud to all family-linked devices
        let config = ManagedSettingsStore()
        
        // Block adult content
        config.webContent.blockedByFilter = .all
        config.webContent.filterStrength = .strict
        
        // Block specific app categories
        config.shield.applicationCategories = .specific([
            .socialNetworking,
            .entertainment  // Dating apps fall under this
        ])
        
        // Store configuration - syncs automatically via iCloud
        try await config.save()
    }
}
```

2. **Cross-Device Synchronization via iCloud**

```swift
import CloudKit

class SafeGuardSyncManager {
    private let container = CKContainer.default()
    private let database: CKDatabase
    
    init() {
        self.database = container.privateCloudDatabase
    }
    
    // Store configuration in iCloud
    func syncConfigurationToCloud(_ config: SafeGuardConfiguration) async throws {
        let record = CKRecord(recordType: "SafeGuardConfig")
        record["userId"] = config.userId
        record["blockAdultContent"] = config.blockAdultContent ? 1 : 0
        record["blockDatingApps"] = config.blockDatingApps ? 1 : 0
        record["restrictCalls"] = config.restrictCalls ? 1 : 0
        record["timestamp"] = Date()
        
        try await database.save(record)
        
        // Trigger push notification to all devices
        await notifyAllDevices()
    }
    
    // Subscribe to configuration changes
    func subscribeToConfigChanges() async throws {
        let subscription = CKQuerySubscription(
            recordType: "SafeGuardConfig",
            predicate: NSPredicate(value: true),
            options: [.firesOnRecordCreation, .firesOnRecordUpdate]
        )
        
        let notification = CKSubscription.NotificationInfo()
        notification.shouldSendContentAvailable = true  // Silent push
        subscription.notificationInfo = notification
        
        try await database.save(subscription)
    }
    
    // Fetch latest configuration from iCloud
    func fetchLatestConfiguration() async throws -> SafeGuardConfiguration {
        let query = CKQuery(
            recordType: "SafeGuardConfig",
            predicate: NSPredicate(value: true)
        )
        query.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        
        let results = try await database.records(matching: query)
        guard let record = results.matchResults.first?.1.get() else {
            throw SafeGuardError.noConfigurationFound
        }
        
        return SafeGuardConfiguration(from: record)
    }
}
```

3. **Device Registration & Tracking**

```swift
import UIKit
import CoreTelephony

class DeviceRegistrationManager {
    func registerDevice() async throws {
        let deviceInfo = DeviceInfo(
            deviceId: UIDevice.current.identifierForVendor?.uuidString ?? "",
            deviceName: UIDevice.current.name,
            deviceModel: UIDevice.current.model,
            osVersion: UIDevice.current.systemVersion,
            fcmToken: await getFCMToken(),
            capabilities: getDeviceCapabilities()
        )
        
        // Register with SOBERSYNQ backend
        try await APIClient.shared.registerDevice(deviceInfo)
    }
    
    private func getDeviceCapabilities() -> DeviceCapabilities {
        return DeviceCapabilities(
            supportsScreenTime: isScreenTimeAvailable(),
            supportsShieldActions: isShieldActionsAvailable(),
            supportsFamilyControls: isFamilyControlsAvailable(),
            supportsDeviceActivity: isDeviceActivityAvailable()
        )
    }
    
    private func isScreenTimeAvailable() -> Bool {
        if #available(iOS 15.0, *) {
            return true
        }
        return false
    }
}
```

#### Option 2: MDM Profile (For Court-Ordered/Clinical Use)

For users with court-ordered monitoring or in clinical settings, we can use Mobile Device Management profiles for more robust control:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>PayloadContent</key>
    <array>
        <dict>
            <key>PayloadType</key>
            <string>com.apple.applicationaccess</string>
            
            <!-- Block Safari and web browsing -->
            <key>allowSafari</key>
            <false/>
            
            <!-- Block App Store -->
            <key>allowAppInstallation</key>
            <false/>
            
            <!-- Block specific apps by bundle ID -->
            <key>blacklistedAppBundleIDs</key>
            <array>
                <string>com.tinder.app</string>
                <string>com.grindr.grindr</string>
                <string>com.bumble.app</string>
            </array>
            
            <!-- Enable content restrictions -->
            <key>ratingApps</key>
            <integer>200</integer>  <!-- 4+ rating only -->
            
            <key>ratingRegion</key>
            <string>us</string>
        </dict>
        
        <!-- Web Content Filter -->
        <dict>
            <key>PayloadType</key>
            <string>com.apple.webcontentfilter</string>
            <key>FilterType</key>
            <string>BuiltIn</string>
            <key>AutoFilterEnabled</key>
            <true/>
            <key>PermittedURLs</key>
            <array>
                <!-- Only allow specific recovery websites -->
                <string>sobersynq.org</string>
                <string>aa.org</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
```

### iOS App Implementation

```swift
// SafeGuardViewController.swift
import UIKit
import FamilyControls
import DeviceActivity

class SafeGuardViewController: UIViewController {
    private let viewModel = SafeGuardViewModel()
    
    @IBAction func toggleSafeGuard(_ sender: UISwitch) {
        Task {
            if sender.isOn {
                await enableSafeGuard()
            } else {
                await disableSafeGuard()
            }
        }
    }
    
    private func enableSafeGuard() async {
        do {
            // 1. Request authorization
            try await viewModel.requestAuthorization()
            
            // 2. Apply restrictions locally
            try await viewModel.applyRestrictions()
            
            // 3. Sync to backend (triggers other devices)
            try await viewModel.syncToBackend()
            
            // 4. Register for push notifications
            try await viewModel.registerForSync()
            
            showSuccess("SafeGuard enabled on all devices")
        } catch {
            showError("Failed to enable SafeGuard: \(error)")
        }
    }
    
    private func disableSafeGuard() async {
        // Requires accountability partner authorization
        let authorized = await viewModel.requestPartnerAuthorization()
        
        guard authorized else {
            showError("Accountability partner authorization required")
            return
        }
        
        do {
            try await viewModel.removeRestrictions()
            try await viewModel.syncToBackend()
            showSuccess("SafeGuard disabled on all devices")
        } catch {
            showError("Failed to disable SafeGuard: \(error)")
        }
    }
}

// SafeGuardViewModel.swift
class SafeGuardViewModel: ObservableObject {
    private let authCenter = AuthorizationCenter.shared
    private let store = ManagedSettingsStore()
    private let syncManager = SafeGuardSyncManager()
    private let apiClient = APIClient.shared
    
    @Published var isEnabled = false
    @Published var devices: [Device] = []
    
    func requestAuthorization() async throws {
        try await authCenter.requestAuthorization(for: .individual)
    }
    
    func applyRestrictions() async throws {
        // Adult content blocking
        store.webContent.blockedByFilter = .all
        store.webContent.filterStrength = .strict
        
        // App category blocking
        let blockedCategories: Set<ActivityCategoryToken> = [
            .socialNetworking,
            .entertainment
        ]
        store.shield.applicationCategories = ShieldSettings.ActivityCategoryPolicy.specific(blockedCategories)
        
        // Specific app blocking
        let blockedApps = try await getBlockedApps()
        store.shield.applications = blockedApps
        
        // Web domain blocking
        let blockedDomains = getBlockedDomains()
        store.shield.webDomains = blockedDomains
        
        // Communication restrictions (if enabled)
        if let approvedContacts = try await getApprovedContacts() {
            store.shield.contactStore = approvedContacts
        }
    }
    
    func syncToBackend() async throws {
        let config = SafeGuardConfiguration(
            userId: UserManager.shared.currentUserId,
            enabled: true,
            blockAdultContent: true,
            blockDatingApps: true,
            restrictCalls: true,
            devices: devices
        )
        
        // Save to backend
        try await apiClient.updateSafeGuardConfig(config)
        
        // Trigger sync to all devices
        try await apiClient.triggerDeviceSync()
    }
    
    func registerForSync() async throws {
        // Subscribe to push notifications for config changes
        try await syncManager.subscribeToConfigChanges()
        
        // Register device with FCM/APNs
        let token = try await getDeviceToken()
        try await apiClient.registerDeviceToken(token)
    }
    
    private func getBlockedApps() async throws -> Set<ApplicationToken> {
        // Fetch list of apps to block from backend
        let appList = try await apiClient.getBlockedAppList()
        
        // Convert to ApplicationTokens
        var tokens = Set<ApplicationToken>()
        for appId in appList {
            if let token = ApplicationToken(bundleIdentifier: appId) {
                tokens.insert(token)
            }
        }
        return tokens
    }
    
    private func getBlockedDomains() -> Set<WebDomain> {
        // Hardcoded list + user-specific from backend
        var domains = Set<WebDomain>()
        
        // Adult content domains
        let adultDomains = [
            "pornhub.com", "xvideos.com", "xnxx.com", "xhamster.com",
            "redtube.com", "youporn.com", "tube8.com", "xtube.com"
        ]
        
        // Dating app domains
        let datingDomains = [
            "tinder.com", "grindr.com", "bumble.com", "hinge.co",
            "match.com", "okcupid.com", "pof.com", "zoosk.com"
        ]
        
        for domain in adultDomains + datingDomains {
            domains.insert(WebDomain(domain: domain))
        }
        
        return domains
    }
}
```

### Handling Silent Push for Sync

```swift
// AppDelegate.swift
import UserNotifications

class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        // Check if this is a SafeGuard sync notification
        guard let syncType = userInfo["sync_type"] as? String,
              syncType == "safeguard_config" else {
            completionHandler(.noData)
            return
        }
        
        Task {
            do {
                // Fetch latest configuration from backend
                let config = try await APIClient.shared.fetchSafeGuardConfig()
                
                // Apply restrictions locally
                let manager = SafeGuardManager.shared
                try await manager.applyConfiguration(config)
                
                completionHandler(.newData)
            } catch {
                print("Failed to sync SafeGuard config: \(error)")
                completionHandler(.failed)
            }
        }
    }
}
```

---

## Android Implementation (Google Ecosystem)

### Overview

Android provides device management through:
- **Digital Wellbeing API** (Android 9+)
- **Family Link** for cross-device management
- **Work Profile** for enterprise-level restrictions
- **Firebase Cloud Messaging** for push sync

### Technical Approach

#### Option 1: Digital Wellbeing + Family Link

```kotlin
// SafeGuardManager.kt
import android.content.Context
import com.google.android.apps.wellbeing.api.UsageStatsManager
import android.app.admin.DevicePolicyManager

class SafeGuardManager(private val context: Context) {
    private val devicePolicyManager = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
    private val usageStatsManager = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    
    // Request device admin permission
    suspend fun requestDeviceAdminPermission(): Boolean {
        val componentName = ComponentName(context, SafeGuardDeviceAdminReceiver::class.java)
        
        val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
            putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, componentName)
            putExtra(
                DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                "SOBERSYNQ SafeGuard Mode requires device admin to manage content restrictions"
            )
        }
        
        return withContext(Dispatchers.Main) {
            val result = CompletableDeferred<Boolean>()
            context.startActivityForResult(intent, REQUEST_CODE_ENABLE_ADMIN) { resultCode ->
                result.complete(resultCode == Activity.RESULT_OK)
            }
            result.await()
        }
    }
    
    // Apply restrictions
    suspend fun applyRestrictions(config: SafeGuardConfiguration) {
        withContext(Dispatchers.IO) {
            // Block adult content via DNS filtering
            blockAdultContentDNS()
            
            // Hide/suspend dating apps
            blockDatingApps(config.blockedApps)
            
            // Restrict communications
            if (config.restrictCalls) {
                restrictCommunications(config.approvedContacts)
            }
            
            // Set up usage limits
            setAppUsageLimits(config.appLimits)
            
            // Sync to other devices via Firebase
            syncToFirebase(config)
        }
    }
    
    private fun blockAdultContentDNS() {
        // Use Android's Private DNS feature with CleanBrowsing or similar
        val resolver = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        
        // Set DNS to family-safe resolver
        val dnsServers = listOf(
            InetAddress.getByName("185.228.168.168"), // CleanBrowsing Family Filter
            InetAddress.getByName("185.228.169.168")
        )
        
        // Apply DNS configuration
        val builder = LinkProperties.Builder()
            .setDnsServers(dnsServers)
        
        // This requires VPN or device admin permissions
        applyDNSConfiguration(builder.build())
    }
    
    private fun blockDatingApps(appList: List<String>) {
        val componentName = ComponentName(context, SafeGuardDeviceAdminReceiver::class.java)
        
        appList.forEach { packageName ->
            try {
                // Hide the app from launcher
                devicePolicyManager.setApplicationHidden(componentName, packageName, true)
                
                // Suspend the app
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    devicePolicyManager.setPackagesSuspended(
                        componentName,
                        arrayOf(packageName),
                        true
                    )
                }
            } catch (e: Exception) {
                Log.e("SafeGuard", "Failed to block app: $packageName", e)
            }
        }
    }
    
    private fun restrictCommunications(approvedContacts: List<Contact>) {
        // Create a whitelist of approved contacts
        val contactFilter = ContactFilter(approvedContacts)
        
        // Register call interceptor
        registerCallInterceptor(contactFilter)
        
        // Register SMS interceptor  
        registerSMSInterceptor(contactFilter)
    }
    
    private fun syncToFirebase(config: SafeGuardConfiguration) {
        val firestore = FirebaseFirestore.getInstance()
        val userId = FirebaseAuth.getInstance().currentUser?.uid ?: return
        
        firestore.collection("safeguard_configs")
            .document(userId)
            .set(config.toMap())
            .addOnSuccessListener {
                // Trigger FCM push to all devices
                sendFCMNotification(userId)
            }
            .addOnFailureListener { e ->
                Log.e("SafeGuard", "Failed to sync config", e)
            }
    }
}

// DeviceAdminReceiver.kt
class SafeGuardDeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onEnabled(context: Context, intent: Intent) {
        super.onEnabled(context, intent)
        Toast.makeText(context, "SafeGuard Mode enabled", Toast.LENGTH_SHORT).show()
    }
    
    override fun onDisabled(context: Context, intent: Intent) {
        super.onDisabled(context, intent)
        Toast.makeText(context, "SafeGuard Mode disabled", Toast.LENGTH_SHORT).show()
    }
    
    override fun onPasswordChanged(context: Context, intent: Intent, user: UserHandle) {
        // Notify accountability partner of password change
        SafeGuardManager(context).notifyPartnerOfPasswordChange()
    }
}
```

#### Option 2: Work Profile (For Clinical/Court-Ordered Use)

```kotlin
// WorkProfileManager.kt
class WorkProfileManager(private val context: Context) {
    private val devicePolicyManager = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
    
    fun setupWorkProfile() {
        val componentName = ComponentName(context, SafeGuardDeviceAdminReceiver::class.java)
        
        // Set up work profile restrictions
        devicePolicyManager.apply {
            // Disable camera for adult content creation
            setCameraDisabled(componentName, true)
            
            // Disable screenshot
            setScreenCaptureDisabled(componentName, true)
            
            // Set password quality requirements
            setPasswordQuality(
                componentName,
                DevicePolicyManager.PASSWORD_QUALITY_NUMERIC_COMPLEX
            )
            setPasswordMinimumLength(componentName, 6)
            
            // Add user restrictions
            addUserRestriction(componentName, UserManager.DISALLOW_INSTALL_APPS)
            addUserRestriction(componentName, UserManager.DISALLOW_UNINSTALL_APPS)
            
            // Set up app whitelist
            setPackagesSuspended(
                componentName,
                getBlockedApps().toTypedArray(),
                true
            )
        }
    }
    
    private fun getBlockedApps(): List<String> {
        return listOf(
            "com.tinder",
            "com.grindr.android",
            "com.bumble.app",
            "com.match.android.matchmobile",
            "com.okcupid.mobile",
            // ... more apps
        )
    }
}
```

### Firebase Cloud Messaging for Cross-Device Sync

```kotlin
// SafeGuardMessagingService.kt
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

class SafeGuardMessagingService : FirebaseMessagingService() {
    override fun onMessageReceived(remoteMessage: RemoteMessage) {
        // Check if message is SafeGuard config update
        if (remoteMessage.data["type"] == "safeguard_config_update") {
            handleConfigUpdate(remoteMessage.data)
        }
    }
    
    private fun handleConfigUpdate(data: Map<String, String>) {
        lifecycleScope.launch {
            try {
                // Fetch latest config from Firestore
                val config = fetchLatestConfig()
                
                // Apply restrictions
                val manager = SafeGuardManager(applicationContext)
                manager.applyRestrictions(config)
                
                // Notify user
                showNotification("SafeGuard Mode updated on this device")
            } catch (e: Exception) {
                Log.e("SafeGuard", "Failed to update config", e)
            }
        }
    }
    
    private suspend fun fetchLatestConfig(): SafeGuardConfiguration {
        val firestore = FirebaseFirestore.getInstance()
        val userId = FirebaseAuth.getInstance().currentUser?.uid
            ?: throw IllegalStateException("User not logged in")
        
        val document = firestore.collection("safeguard_configs")
            .document(userId)
            .get()
            .await()
        
        return document.toObject(SafeGuardConfiguration::class.java)
            ?: throw IllegalStateException("Config not found")
    }
    
    override fun onNewToken(token: String) {
        // Send FCM token to backend
        lifecycleScope.launch {
            try {
                APIClient.registerFCMToken(token)
            } catch (e: Exception) {
                Log.e("SafeGuard", "Failed to register FCM token", e)
            }
        }
    }
}
```

---

## Backend Synchronization System

### Database Schema

```sql
-- Users table (existing)
CREATE TABLE users (
    id UUID PRIMARY KEY,
    email VARCHAR(255) UNIQUE NOT NULL,
    name VARCHAR(255),
    clean_date DATE,
    created_at TIMESTAMP DEFAULT NOW()
);

-- Devices table
CREATE TABLE devices (
    id UUID PRIMARY KEY,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    device_id VARCHAR(255) UNIQUE NOT NULL, -- UUID from device
    device_name VARCHAR(255),
    device_type VARCHAR(50), -- 'ios', 'android', 'web'
    device_model VARCHAR(100),
    os_version VARCHAR(50),
    fcm_token TEXT, -- For push notifications
    apns_token TEXT, -- For iOS push
    last_sync TIMESTAMP,
    status VARCHAR(50) DEFAULT 'active', -- 'active', 'inactive', 'pending'
    capabilities JSONB, -- Device-specific capabilities
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_devices_user_id ON devices(user_id);
CREATE INDEX idx_devices_status ON devices(status);

-- SafeGuard configurations table
CREATE TABLE safeguard_configs (
    id UUID PRIMARY KEY,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    enabled BOOLEAN DEFAULT false,
    block_adult_content BOOLEAN DEFAULT true,
    block_dating_apps BOOLEAN DEFAULT true,
    block_social_media BOOLEAN DEFAULT false,
    restrict_calls BOOLEAN DEFAULT false,
    restrict_messaging BOOLEAN DEFAULT false,
    prevent_app_install BOOLEAN DEFAULT true,
    schedule_enabled BOOLEAN DEFAULT false,
    schedule_start TIME,
    schedule_end TIME,
    custom_blocked_sites TEXT[], -- Array of domains
    custom_blocked_apps TEXT[], -- Array of bundle IDs
    version INTEGER DEFAULT 1, -- For conflict resolution
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(user_id)
);

-- Approved contacts table
CREATE TABLE approved_contacts (
    id UUID PRIMARY KEY,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    phone VARCHAR(50) NOT NULL,
    relationship VARCHAR(100),
    priority INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_approved_contacts_user_id ON approved_contacts(user_id);

-- Sync log table (for debugging and audit)
CREATE TABLE safeguard_sync_log (
    id UUID PRIMARY KEY,
    user_id UUID REFERENCES users(id),
    device_id UUID REFERENCES devices(id),
    sync_type VARCHAR(50), -- 'config_update', 'restriction_applied', 'override_request'
    status VARCHAR(50), -- 'success', 'failed', 'pending'
    details JSONB,
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_sync_log_user_id ON safeguard_sync_log(user_id);
CREATE INDEX idx_sync_log_device_id ON safeguard_sync_log(device_id);
CREATE INDEX idx_sync_log_created_at ON safeguard_sync_log(created_at DESC);

-- Activity log table (existing, add SafeGuard events)
ALTER TABLE activity_logs ADD COLUMN device_id UUID REFERENCES devices(id);
```

### API Endpoints

```typescript
// Device Management
POST   /api/v1/devices/register              // Register a new device
GET    /api/v1/devices                        // List all user's devices
GET    /api/v1/devices/:deviceId              // Get specific device info
PUT    /api/v1/devices/:deviceId              // Update device info
DELETE /api/v1/devices/:deviceId              // Unregister device
POST   /api/v1/devices/:deviceId/sync         // Manually trigger sync

// SafeGuard Configuration
POST   /api/v1/safeguard/config               // Create/update configuration
GET    /api/v1/safeguard/config               // Get user's configuration
PATCH  /api/v1/safeguard/config               // Partial update
POST   /api/v1/safeguard/enable               // Enable SafeGuard (all devices)
POST   /api/v1/safeguard/disable              // Disable SafeGuard (requires auth)
POST   /api/v1/safeguard/sync                 // Trigger sync to all devices

// Approved Contacts
POST   /api/v1/safeguard/contacts             // Add approved contact
GET    /api/v1/safeguard/contacts             // List approved contacts
PUT    /api/v1/safeguard/contacts/:contactId  // Update contact
DELETE /api/v1/safeguard/contacts/:contactId  // Remove contact

// Sync Status
GET    /api/v1/safeguard/sync/status          // Get sync status for all devices
GET    /api/v1/safeguard/sync/log             // Get sync history
```

### Node.js/Express Backend Implementation

```typescript
// src/services/SafeGuardSyncService.ts
import { PrismaClient } from '@prisma/client';
import admin from 'firebase-admin';
import apn from 'apn';

interface SafeGuardConfiguration {
  userId: string;
  enabled: boolean;
  blockAdultContent: boolean;
  blockDatingApps: boolean;
  restrictCalls: boolean;
  // ... other fields
}

class SafeGuardSyncService {
  private prisma: PrismaClient;
  private fcm: admin.messaging.Messaging;
  private apnProvider: apn.Provider;
  
  constructor() {
    this.prisma = new PrismaClient();
    this.fcm = admin.messaging();
    
    // Initialize APNs
    this.apnProvider = new apn.Provider({
      token: {
        key: process.env.APNS_KEY_PATH!,
        keyId: process.env.APNS_KEY_ID!,
        teamId: process.env.APNS_TEAM_ID!,
      },
      production: process.env.NODE_ENV === 'production'
    });
  }
  
  async updateConfiguration(userId: string, config: Partial<SafeGuardConfiguration>) {
    // 1. Update configuration in database
    const updated = await this.prisma.safeguardConfig.upsert({
      where: { userId },
      update: {
        ...config,
        version: { increment: 1 },
        updatedAt: new Date()
      },
      create: {
        userId,
        ...config,
        version: 1
      }
    });
    
    // 2. Log the change
    await this.prisma.safeguardSyncLog.create({
      data: {
        userId,
        syncType: 'config_update',
        status: 'pending',
        details: config
      }
    });
    
    // 3. Trigger sync to all devices
    await this.syncToAllDevices(userId);
    
    return updated;
  }
  
  async syncToAllDevices(userId: string) {
    // Get all active devices for user
    const devices = await this.prisma.device.findMany({
      where: {
        userId,
        status: 'active'
      }
    });
    
    // Get latest configuration
    const config = await this.prisma.safeguardConfig.findUnique({
      where: { userId }
    });
    
    if (!config) {
      throw new Error('Configuration not found');
    }
    
    // Send push notifications to all devices
    const syncPromises = devices.map(device => {
      if (device.deviceType === 'ios') {
        return this.sendAPNsNotification(device, config);
      } else if (device.deviceType === 'android') {
        return this.sendFCMNotification(device, config);
      }
    });
    
    const results = await Promise.allSettled(syncPromises);
    
    // Log results
    for (let i = 0; i < results.length; i++) {
      const result = results[i];
      const device = devices[i];
      
      await this.prisma.safeguardSyncLog.create({
        data: {
          userId,
          deviceId: device.id,
          syncType: 'config_sync',
          status: result.status === 'fulfilled' ? 'success' : 'failed',
          details: {
            error: result.status === 'rejected' ? result.reason : null
          }
        }
      });
    }
    
    return results;
  }
  
  private async sendAPNsNotification(device: any, config: SafeGuardConfiguration) {
    if (!device.apnsToken) {
      throw new Error('Device has no APNs token');
    }
    
    const notification = new apn.Notification({
      topic: 'org.sobersynq.app',
      contentAvailable: true, // Silent push
      payload: {
        sync_type: 'safeguard_config',
        config_version: config.version,
        timestamp: Date.now()
      }
    });
    
    const result = await this.apnProvider.send(notification, device.apnsToken);
    
    if (result.failed.length > 0) {
      throw new Error(`APNs push failed: ${result.failed[0].response.reason}`);
    }
    
    // Update last sync time
    await this.prisma.device.update({
      where: { id: device.id },
      data: { lastSync: new Date() }
    });
  }
  
  private async sendFCMNotification(device: any, config: SafeGuardConfiguration) {
    if (!device.fcmToken) {
      throw new Error('Device has no FCM token');
    }
    
    const message: admin.messaging.Message = {
      token: device.fcmToken,
      data: {
        type: 'safeguard_config_update',
        config_version: String(config.version),
        timestamp: String(Date.now())
      },
      android: {
        priority: 'high',
        // Silent notification
      }
    };
    
    await this.fcm.send(message);
    
    // Update last sync time
    await this.prisma.device.update({
      where: { id: device.id },
      data: { lastSync: new Date() }
    });
  }
  
  async registerDevice(userId: string, deviceInfo: any) {
    const device = await this.prisma.device.upsert({
      where: { deviceId: deviceInfo.deviceId },
      update: {
        deviceName: deviceInfo.deviceName,
        osVersion: deviceInfo.osVersion,
        fcmToken: deviceInfo.fcmToken,
        apnsToken: deviceInfo.apnsToken,
        capabilities: deviceInfo.capabilities,
        status: 'active',
        updatedAt: new Date()
      },
      create: {
        userId,
        ...deviceInfo,
        status: 'active'
      }
    });
    
    // Immediately sync current configuration to new device
    await this.syncToDevice(device.id);
    
    return device;
  }
  
  async syncToDevice(deviceId: string) {
    const device = await this.prisma.device.findUnique({
      where: { id: deviceId },
      include: { user: true }
    });
    
    if (!device) {
      throw new Error('Device not found');
    }
    
    const config = await this.prisma.safeguardConfig.findUnique({
      where: { userId: device.userId }
    });
    
    if (!config) {
      return; // No configuration to sync
    }
    
    if (device.deviceType === 'ios') {
      await this.sendAPNsNotification(device, config);
    } else if (device.deviceType === 'android') {
      await this.sendFCMNotification(device, config);
    }
  }
  
  async getSyncStatus(userId: string) {
    const devices = await this.prisma.device.findMany({
      where: { userId },
      include: {
        syncLogs: {
          orderBy: { createdAt: 'desc' },
          take: 1
        }
      }
    });
    
    return devices.map(device => ({
      deviceId: device.id,
      deviceName: device.deviceName,
      deviceType: device.deviceType,
      lastSync: device.lastSync,
      status: device.status,
      lastSyncLog: device.syncLogs[0]
    }));
  }
}

export default new SafeGuardSyncService();
```

### API Routes

```typescript
// src/routes/safeguard.routes.ts
import express from 'express';
import SafeGuardSyncService from '../services/SafeGuardSyncService';
import { authenticateUser } from '../middleware/auth';
import { validateAccountabilityPartner } from '../middleware/accountability';

const router = express.Router();

// All routes require authentication
router.use(authenticateUser);

// Enable SafeGuard Mode
router.post('/enable', async (req, res) => {
  try {
    const { userId } = req.user;
    const config = {
      enabled: true,
      blockAdultContent: true,
      blockDatingApps: true,
      ...req.body
    };
    
    const result = await SafeGuardSyncService.updateConfiguration(userId, config);
    
    res.json({
      success: true,
      message: 'SafeGuard Mode enabled on all devices',
      config: result
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// Disable SafeGuard Mode (requires accountability partner authorization)
router.post('/disable', validateAccountabilityPartner, async (req, res) => {
  try {
    const { userId } = req.user;
    
    const result = await SafeGuardSyncService.updateConfiguration(userId, {
      enabled: false
    });
    
    res.json({
      success: true,
      message: 'SafeGuard Mode disabled on all devices',
      config: result
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// Update configuration
router.patch('/config', async (req, res) => {
  try {
    const { userId } = req.user;
    const config = req.body;
    
    const result = await SafeGuardSyncService.updateConfiguration(userId, config);
    
    res.json({
      success: true,
      config: result
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// Get sync status
router.get('/sync/status', async (req, res) => {
  try {
    const { userId } = req.user;
    const status = await SafeGuardSyncService.getSyncStatus(userId);
    
    res.json({
      success: true,
      devices: status
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// Register device
router.post('/devices/register', async (req, res) => {
  try {
    const { userId } = req.user;
    const deviceInfo = req.body;
    
    const device = await SafeGuardSyncService.registerDevice(userId, deviceInfo);
    
    res.json({
      success: true,
      device
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// Manually trigger sync
router.post('/sync', async (req, res) => {
  try {
    const { userId } = req.user;
    await SafeGuardSyncService.syncToAllDevices(userId);
    
    res.json({
      success: true,
      message: 'Sync triggered for all devices'
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

export default router;
```

---

## User Consent & Privacy

### Consent Flow

```typescript
// ConsentManager.ts
class ConsentManager {
  async requestSafeGuardConsent(): Promise<boolean> {
    // Show detailed consent screen
    const consent = await showConsentDialog({
      title: 'SafeGuard Mode Permission Request',
      sections: [
        {
          title: 'What SafeGuard Mode Does',
          content: [
            '• Blocks access to adult content and websites',
            '• Hides or suspends dating and hookup apps',
            '• Restricts calls/messages to approved contacts only',
            '• Applies these restrictions to ALL your linked devices',
            '• Sends your settings to your Accountability Partner'
          ]
        },
        {
          title: 'What Information We Collect',
          content: [
            '• List of devices signed into your account',
            '• Device models and operating system versions',
            '• Apps installed on your devices (for blocking)',
            '• Websites you attempt to access (for logging)',
            '• Your phone contact list (for approved contacts)'
          ]
        },
        {
          title: 'Your Rights',
          content: [
            '• You can disable SafeGuard Mode at any time',
            '• Disabling requires your Accountability Partner\'s approval',
            '• You can request a 30-minute emergency override',
            '• You can view all logged activity',
            '• You can remove devices from your account'
          ]
        },
        {
          title: 'Data Sharing',
          content: [
            '• Your Accountability Partner can view your activity logs',
            '• Your Partner can see which devices you have',
            '• Your Partner can see when you attempt to bypass restrictions',
            '• We do NOT share your data with third parties',
            '• All data is encrypted in transit and at rest'
          ]
        }
      ],
      checkboxes: [
        {
          id: 'understand_restrictions',
          label: 'I understand that SafeGuard Mode will restrict my device access',
          required: true
        },
        {
          id: 'authorize_partner',
          label: 'I authorize my Accountability Partner to manage these restrictions',
          required: true
        },
        {
          id: 'consent_data_collection',
          label: 'I consent to SOBERSYNQ collecting the data listed above',
          required: true
        },
        {
          id: 'acknowledge_all_devices',
          label: 'I understand this will affect ALL my linked devices',
          required: true
        }
      ],
      continueButtonText: 'Enable SafeGuard Mode',
      cancelButtonText: 'Cancel'
    });
    
    if (consent.accepted) {
      // Log consent
      await this.logConsent({
        userId: getCurrentUserId(),
        consentType: 'safeguard_mode',
        version: '1.0',
        timestamp: new Date(),
        checkboxes: consent.checkboxes,
        ipAddress: await getIPAddress(),
        userAgent: getUserAgent()
      });
      
      return true;
    }
    
    return false;
  }
  
  async requestDeviceAdminConsent(platform: 'ios' | 'android'): Promise<boolean> {
    const message = platform === 'ios'
      ? 'SafeGuard Mode needs Screen Time permissions to manage content restrictions. You\'ll be asked to set up Family Sharing if you haven\'t already.'
      : 'SafeGuard Mode needs Device Administrator permissions to manage content restrictions. This allows the app to hide/suspend apps and restrict device features.';
    
    return await showConfirmDialog({
      title: 'Permission Required',
      message,
      confirmText: 'Grant Permission',
      cancelText: 'Cancel'
    });
  }
}
```

### Privacy Policy Addendum

```markdown
## SafeGuard Mode Privacy Policy

### What is SafeGuard Mode?
SafeGuard Mode is a voluntary feature that allows you to restrict access to adult content, dating apps, and other potentially triggering content across all your devices. It is designed to support your recovery journey.

### What Data We Collect
When you enable SafeGuard Mode, we collect and process:
- **Device Information**: Device IDs, models, OS versions
- **App Information**: List of installed apps (to determine what to block)
- **Website Access Attempts**: URLs you try to access (for logging and blocking)
- **Contact Information**: Your phone contacts (to create approved contact list)
- **Usage Data**: When you use your device, which apps you open
- **Location Data**: (Optional) To prevent access to locations associated with triggers

### How We Use This Data
- **Applying Restrictions**: To block content across your devices
- **Activity Logging**: To provide transparency to you and your Accountability Partner
- **Analytics**: To improve SafeGuard Mode effectiveness (anonymized)
- **Support**: To help troubleshoot issues

### Who Can See This Data
- **You**: Full access to all your data and logs
- **Your Accountability Partner**: Can view activity logs, device list, and restriction settings
- **SOBERSYNQ Staff**: Only for technical support (with your permission)
- **No One Else**: We never sell or share your data with third parties

### Data Retention
- Activity logs: Kept for 1 year, then anonymized
- Device information: Kept while device is registered
- Configuration settings: Kept while SafeGuard is enabled

### Your Rights
- **Access**: Request a copy of all your SafeGuard data
- **Deletion**: Delete your SafeGuard data at any time
- **Correction**: Correct any inaccurate information
- **Portability**: Export your data in a readable format

### Disabling SafeGuard Mode
You can disable SafeGuard Mode at any time, but:
- Your Accountability Partner will be notified
- Partner approval may be required (if configured)
- All restrictions will be removed within 5 minutes
- Your data will be retained per our retention policy

### Security
All SafeGuard data is:
- Encrypted in transit (TLS 1.3)
- Encrypted at rest (AES-256)
- Access-controlled (role-based permissions)
- Regularly audited for security

### Questions?
Contact privacy@sobersynq.org
```

---

## Implementation Roadmap

### Phase 1: Single-Device MVP (Weeks 1-3)

**Goal**: Get SafeGuard working on ONE device (iOS first)

**Deliverables**:
- [ ] iOS Screen Time integration
- [ ] Basic content blocking (adult sites, dating apps)
- [ ] Local configuration storage
- [ ] User consent flow
- [ ] Basic activity logging

**Code Focus**:
- `SafeGuardManager.swift` - Core restriction logic
- `ConsentViewController.swift` - User consent
- Backend API stub (returns success)

### Phase 2: Backend + Push Notifications (Weeks 4-6)

**Goal**: Enable configuration storage and push sync

**Deliverables**:
- [ ] PostgreSQL schema implementation
- [ ] REST API endpoints
- [ ] APNs integration for iOS
- [ ] FCM integration for Android
- [ ] Device registration system

**Code Focus**:
- `SafeGuardSyncService.ts` - Backend sync logic
- `safeguard.routes.ts` - API endpoints
- Push notification infrastructure

### Phase 3: Multi-Device Sync (Weeks 7-9)

**Goal**: Make it work across multiple iOS devices

**Deliverables**:
- [ ] iCloud configuration sync
- [ ] Device list management
- [ ] Silent push handling
- [ ] Conflict resolution
- [ ] Sync status dashboard

**Code Focus**:
- `SafeGuardSyncManager.swift` - iCloud sync
- `DeviceListViewController.swift` - Device management UI
- Sync debugging tools

### Phase 4: Android Implementation (Weeks 10-13)

**Goal**: Add Android support with same features

**Deliverables**:
- [ ] Android Digital Wellbeing integration
- [ ] Work Profile setup (optional)
- [ ] FCM push handling
- [ ] Firestore sync
- [ ] Android UI

**Code Focus**:
- `SafeGuardManager.kt` - Android restrictions
- `SafeGuardMessagingService.kt` - FCM handling
- UI parity with iOS

### Phase 5: Accountability Partner Dashboard (Weeks 14-16)

**Goal**: Give partners control and visibility

**Deliverables**:
- [ ] Web dashboard for partners
- [ ] Mobile partner app
- [ ] Real-time activity feed
- [ ] Remote configuration updates
- [ ] Override approval system

**Code Focus**:
- React dashboard
- Partner mobile app (React Native)
- WebSocket for real-time updates

### Phase 6: Advanced Features (Weeks 17-20)

**Goal**: Progressive restrictions, Celion integration

**Deliverables**:
- [ ] Progressive restriction system (30/90/365 days)
- [ ] Celion AI integration
- [ ] Wearable biometric triggers
- [ ] Court compliance reporting
- [ ] ML-based risk detection

**Code Focus**:
- `ProgressiveRestrictionManager` - Milestone-based easing
- Celion API integration
- Biometric event processors

---

## Code Examples

### Complete iOS Example: End-to-End Flow

```swift
// AppDelegate.swift
import UIKit
import UserNotifications
import FamilyControls

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        
        // Register for remote notifications
        registerForPushNotifications()
        
        // Check if SafeGuard is enabled
        checkSafeGuardStatus()
        
        return true
    }
    
    func registerForPushNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }
    
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let tokenString = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        
        Task {
            do {
                try await APIClient.shared.registerDeviceToken(tokenString)
            } catch {
                print("Failed to register device token: \(error)")
            }
        }
    }
    
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable : Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        
        guard let syncType = userInfo["sync_type"] as? String,
              syncType == "safeguard_config" else {
            completionHandler(.noData)
            return
        }
        
        Task {
            do {
                // Fetch and apply latest configuration
                try await SafeGuardManager.shared.syncFromBackend()
                completionHandler(.newData)
            } catch {
                print("Sync failed: \(error)")
                completionHandler(.failed)
            }
        }
    }
    
    func checkSafeGuardStatus() {
        Task {
            let isEnabled = await SafeGuardManager.shared.isEnabled()
            if isEnabled {
                // Apply restrictions
                try? await SafeGuardManager.shared.applyRestrictions()
            }
        }
    }
}

// SafeGuardManager.swift - Complete Implementation
import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity

@MainActor
class SafeGuardManager: ObservableObject {
    static let shared = SafeGuardManager()
    
    private let authCenter = AuthorizationCenter.shared
    private let store = ManagedSettingsStore()
    private let apiClient = APIClient.shared
    
    @Published var isEnabled = false
    @Published var configuration: SafeGuardConfiguration?
    @Published var devices: [Device] = []
    
    private init() {
        Task {
            await loadConfiguration()
        }
    }
    
    // MARK: - Authorization
    
    func requestAuthorization() async throws {
        try await authCenter.requestAuthorization(for: .individual)
    }
    
    // MARK: - Enable/Disable
    
    func enable() async throws {
        // 1. Request authorization
        try await requestAuthorization()
        
        // 2. Show consent dialog
        let consented = await ConsentManager.shared.requestSafeGuardConsent()
        guard consented else {
            throw SafeGuardError.consentDenied
        }
        
        // 3. Register device
        try await registerCurrentDevice()
        
        // 4. Fetch configuration from backend
        let config = try await apiClient.getSafeGuardConfig()
        self.configuration = config
        
        // 5. Apply restrictions locally
        try await applyRestrictions()
        
        // 6. Enable on backend (syncs to other devices)
        try await apiClient.enableSafeGuard()
        
        self.isEnabled = true
        
        // 7. Register for push notifications
        await registerForSync()
    }
    
    func disable() async throws {
        // Requires accountability partner authorization
        let authorized = await AccountabilityPartnerManager.shared.requestAuthorization(
            reason: "Disable SafeGuard Mode"
        )
        
        guard authorized else {
            throw SafeGuardError.partnerAuthorizationRequired
        }
        
        // Remove restrictions locally
        removeRestrictions()
        
        // Disable on backend (syncs to other devices)
        try await apiClient.disableSafeGuard()
        
        self.isEnabled = false
    }
    
    // MARK: - Apply Restrictions
    
    func applyRestrictions() async throws {
        guard let config = configuration else {
            throw SafeGuardError.configurationNotFound
        }
        
        // Adult content blocking
        if config.blockAdultContent {
            store.webContent.blockedByFilter = .all
            store.webContent.filterStrength = .strict
        }
        
        // App blocking
        if config.blockDatingApps {
            let datingApps = try await getDatingApps()
            store.shield.applications = datingApps
        }
        
        // Web domain blocking
        let blockedDomains = getBlockedDomains(from: config)
        store.shield.webDomains = blockedDomains
        
        // Communication restrictions
        if config.restrictCalls {
            let approvedContacts = try await getApprovedContacts()
            store.shield.contactStore = approvedContacts
        }
        
        // Schedule-based restrictions
        if config.scheduleEnabled,
           let startTime = config.scheduleStart,
           let endTime = config.scheduleEnd {
            setupScheduledRestrictions(start: startTime, end: endTime)
        }
        
        print("✅ SafeGuard restrictions applied")
    }
    
    func removeRestrictions() {
        store.clearAllSettings()
        print("✅ SafeGuard restrictions removed")
    }
    
    // MARK: - Device Management
    
    func registerCurrentDevice() async throws {
        let device = Device(
            deviceId: UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString,
            deviceName: UIDevice.current.name,
            deviceType: "ios",
            deviceModel: UIDevice.current.model,
            osVersion: UIDevice.current.systemVersion,
            capabilities: DeviceCapabilities.current()
        )
        
        try await apiClient.registerDevice(device)
        await loadDevices()
    }
    
    func loadDevices() async {
        do {
            self.devices = try await apiClient.getDevices()
        } catch {
            print("Failed to load devices: \(error)")
        }
    }
    
    // MARK: - Sync
    
    func syncFromBackend() async throws {
        let config = try await apiClient.getSafeGuardConfig()
        self.configuration = config
        
        if config.enabled {
            try await applyRestrictions()
        } else {
            removeRestrictions()
        }
        
        self.isEnabled = config.enabled
    }
    
    func registerForSync() async {
        // Subscribe to push notifications for config changes
        // (Already handled in AppDelegate)
    }
    
    // MARK: - Helper Methods
    
    private func getDatingApps() async throws -> Set<ApplicationToken> {
        let appList = try await apiClient.getBlockedAppList(category: "dating")
        
        var tokens = Set<ApplicationToken>()
        for appBundleId in appList {
            // Note: ApplicationToken(bundleIdentifier:) requires the app to be installed
            // We'll need to check installed apps and match against our list
            if let token = ApplicationToken(bundleIdentifier: appBundleId) {
                tokens.insert(token)
            }
        }
        
        return tokens
    }
    
    private func getBlockedDomains(from config: SafeGuardConfiguration) -> Set<WebDomain> {
        var domains = Set<WebDomain>()
        
        // Add custom blocked sites
        for site in config.customBlockedSites {
            domains.insert(WebDomain(domain: site))
        }
        
        // Add predefined adult content domains
        let adultDomains = [
            "pornhub.com", "xvideos.com", "xnxx.com", "xhamster.com",
            "redtube.com", "youporn.com", "tube8.com"
        ]
        
        for domain in adultDomains {
            domains.insert(WebDomain(domain: domain))
        }
        
        // Add dating site domains
        if config.blockDatingApps {
            let datingDomains = [
                "tinder.com", "grindr.com", "bumble.com", "hinge.co",
                "match.com", "okcupid.com"
            ]
            
            for domain in datingDomains {
                domains.insert(WebDomain(domain: domain))
            }
        }
        
        return domains
    }
    
    private func getApprovedContacts() async throws -> CNContactStore {
        let contacts = try await apiClient.getApprovedContacts()
        
        // Convert to CNContacts and create restricted contact store
        let contactStore = CNContactStore()
        
        // Implementation depends on iOS version
        // For iOS 16+, we can use the new ContactsUI framework
        
        return contactStore
    }
    
    private func setupScheduledRestrictions(start: Date, end: Date) {
        // Use DeviceActivity framework for scheduled restrictions
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: Calendar.current.component(.hour, from: start)),
            intervalEnd: DateComponents(hour: Calendar.current.component(.hour, from: end)),
            repeats: true
        )
        
        // Apply more restrictive settings during scheduled hours
        // This is handled by the ManagedSettings framework
    }
    
    private func loadConfiguration() async {
        do {
            let config = try await apiClient.getSafeGuardConfig()
            self.configuration = config
            self.isEnabled = config.enabled
        } catch {
            print("Failed to load configuration: \(error)")
        }
    }
    
    func isEnabled() async -> Bool {
        return self.isEnabled
    }
}

// Models
struct SafeGuardConfiguration: Codable {
    let userId: String
    let enabled: Bool
    let blockAdultContent: Bool
    let blockDatingApps: Bool
    let blockSocialMedia: Bool
    let restrictCalls: Bool
    let restrictMessaging: Bool
    let preventAppInstall: Bool
    let scheduleEnabled: Bool
    let scheduleStart: Date?
    let scheduleEnd: Date?
    let customBlockedSites: [String]
    let customBlockedApps: [String]
    let version: Int
}

struct Device: Codable {
    let deviceId: String
    let deviceName: String
    let deviceType: String
    let deviceModel: String
    let osVersion: String
    let capabilities: DeviceCapabilities
}

struct DeviceCapabilities: Codable {
    let supportsScreenTime: Bool
    let supportsShieldActions: Bool
    let supportsFamilyControls: Bool
    
    static func current() -> DeviceCapabilities {
        return DeviceCapabilities(
            supportsScreenTime: true,
            supportsShieldActions: true,
            supportsFamilyControls: true
        )
    }
}

enum SafeGuardError: Error {
    case authorizationDenied
    case consentDenied
    case configurationNotFound
    case partnerAuthorizationRequired
    case syncFailed
}
```

### Complete Android Example

```kotlin
// SafeGuardManager.kt - Complete Implementation
package org.sobersynq.safeguard

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import androidx.work.*
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.messaging.FirebaseMessaging
import kotlinx.coroutines.tasks.await
import java.util.concurrent.TimeUnit

class SafeGuardManager private constructor(private val context: Context) {
    private val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
    private val firestore = FirebaseFirestore.getInstance()
    private val auth = FirebaseAuth.getInstance()
    
    companion object {
        @Volatile
        private var instance: SafeGuardManager? = null
        
        fun getInstance(context: Context): SafeGuardManager {
            return instance ?: synchronized(this) {
                instance ?: SafeGuardManager(context.applicationContext).also { instance = it }
            }
        }
    }
    
    // Enable SafeGuard
    suspend fun enable(): Result<Unit> {
        return try {
            // 1. Request device admin permission
            val hasAdmin = requestDeviceAdmin()
            if (!hasAdmin) {
                return Result.failure(Exception("Device admin permission required"))
            }
            
            // 2. Show consent dialog
            val consented = showConsentDialog()
            if (!consented) {
                return Result.failure(Exception("User consent required"))
            }
            
            // 3. Register device
            registerDevice()
            
            // 4. Fetch configuration
            val config = fetchConfiguration()
            
            // 5. Apply restrictions
            applyRestrictions(config)
            
            // 6. Enable on backend
            APIClient.enableSafeGuard()
            
            // 7. Register for FCM
            registerForFCM()
            
            // 8. Schedule periodic sync
            schedulePeriodSync()
            
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
    
    // Disable SafeGuard
    suspend fun disable(): Result<Unit> {
        return try {
            // Requires accountability partner authorization
            val authorized = requestPartnerAuthorization()
            if (!authorized) {
                return Result.failure(Exception("Partner authorization required"))
            }
            
            // Remove restrictions
            removeRestrictions()
            
            // Disable on backend
            APIClient.disableSafeGuard()
            
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
    
    // Apply restrictions
    suspend fun applyRestrictions(config: SafeGuardConfiguration) {
        val componentName = ComponentName(context, SafeGuardDeviceAdminReceiver::class.java)
        
        // Block adult content via DNS
        if (config.blockAdultContent) {
            setupDNSFiltering()
        }
        
        // Block dating apps
        if (config.blockDatingApps) {
            val datingApps = APIClient.getBlockedAppList("dating")
            blockApps(componentName, datingApps)
        }
        
        // Communication restrictions
        if (config.restrictCalls) {
            val approvedContacts = APIClient.getApprovedContacts()
            setupCommunicationRestrictions(componentName, approvedContacts)
        }
        
        // Prevent app installation
        if (config.preventAppInstall) {
            dpm.addUserRestriction(componentName, android.os.UserManager.DISALLOW_INSTALL_APPS)
        }
    }
    
    private fun requestDeviceAdmin(): Boolean {
        val componentName = ComponentName(context, SafeGuardDeviceAdminReceiver::class.java)
        
        return if (!dpm.isAdminActive(componentName)) {
            val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
                putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, componentName)
                putExtra(
                    DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                    "SOBERSYNQ SafeGuard Mode requires device admin permissions"
                )
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            false // Will be true after user grants permission
        } else {
            true
        }
    }
    
    private suspend fun showConsentDialog(): Boolean {
        // Show consent dialog (implementation depends on UI framework)
        return ConsentManager.requestConsent(context)
    }
    
    private suspend fun registerDevice() {
        val deviceInfo = DeviceInfo(
            deviceId = getDeviceId(),
            deviceName = android.os.Build.MODEL,
            deviceType = "android",
            deviceModel = android.os.Build.MODEL,
            osVersion = android.os.Build.VERSION.RELEASE,
            fcmToken = FirebaseMessaging.getInstance().token.await()
        )
        
        APIClient.registerDevice(deviceInfo)
    }
    
    private suspend fun fetchConfiguration(): SafeGuardConfiguration {
        val userId = auth.currentUser?.uid ?: throw Exception("Not logged in")
        
        val doc = firestore.collection("safeguard_configs")
            .document(userId)
            .get()
            .await()
        
        return doc.toObject(SafeGuardConfiguration::class.java)
            ?: throw Exception("Configuration not found")
    }
    
    private fun blockApps(componentName: ComponentName, apps: List<String>) {
        apps.forEach { packageName ->
            try {
                // Hide app
                dpm.setApplicationHidden(componentName, packageName, true)
                
                // Suspend app (Android 9+)
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P) {
                    dpm.setPackagesSuspended(componentName, arrayOf(packageName), true)
                }
            } catch (e: Exception) {
                android.util.Log.e("SafeGuard", "Failed to block app: $packageName", e)
            }
        }
    }
    
    private fun setupDNSFiltering() {
        // Use Android's Private DNS feature
        // This requires user to manually set DNS in settings, OR
        // we can use a VPN-based content filter
        
        // Option 1: Instruct user to set Private DNS
        val dnsProvider = "family-filter.cleanbrowsing.org"
        
        // Option 2: Implement VPN-based filtering
        // (More complex, requires VpnService)
    }
    
    private fun setupCommunicationRestrictions(
        componentName: ComponentName,
        approvedContacts: List<Contact>
    ) {
        // This requires implementing a custom call/SMS interceptor
        // Register broadcast receivers for incoming calls and messages
        
        val callInterceptor = CallInterceptor(approvedContacts)
        callInterceptor.register(context)
        
        val smsInterceptor = SMSInterceptor(approvedContacts)
        smsInterceptor.register(context)
    }
    
    private fun removeRestrictions() {
        val componentName = ComponentName(context, SafeGuardDeviceAdminReceiver::class.java)
        
        // Clear all restrictions
        dpm.clearUserRestriction(componentName, android.os.UserManager.DISALLOW_INSTALL_APPS)
        
        // Unhide all apps
        // (Need to track which apps we hid)
    }
    
    private suspend fun registerForFCM() {
        val token = FirebaseMessaging.getInstance().token.await()
        APIClient.registerFCMToken(token)
    }
    
    private fun schedulePeriodSync() {
        val syncRequest = PeriodicWorkRequestBuilder<SafeGuardSyncWorker>(
            15, TimeUnit.MINUTES
        ).build()
        
        WorkManager.getInstance(context).enqueueUniquePeriodicWork(
            "safeguard_sync",
            ExistingPeriodicWorkPolicy.KEEP,
            syncRequest
        )
    }
    
    private fun getDeviceId(): String {
        return android.provider.Settings.Secure.getString(
            context.contentResolver,
            android.provider.Settings.Secure.ANDROID_ID
        )
    }
    
    private suspend fun requestPartnerAuthorization(): Boolean {
        // Request approval from accountability partner
        return AccountabilityPartnerManager.requestAuthorization(context, "Disable SafeGuard")
    }
}

// SafeGuardSyncWorker.kt - Background sync
class SafeGuardSyncWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {
    
    override suspend fun doWork(): Result {
        return try {
            val manager = SafeGuardManager.getInstance(applicationContext)
            val config = fetchLatestConfiguration()
            manager.applyRestrictions(config)
            Result.success()
        } catch (e: Exception) {
            Result.retry()
        }
    }
    
    private suspend fun fetchLatestConfiguration(): SafeGuardConfiguration {
        val firestore = FirebaseFirestore.getInstance()
        val userId = FirebaseAuth.getInstance().currentUser?.uid
            ?: throw Exception("Not logged in")
        
        val doc = firestore.collection("safeguard_configs")
            .document(userId)
            .get()
            .await()
        
        return doc.toObject(SafeGuardConfiguration::class.java)
            ?: throw Exception("Configuration not found")
    }
}

// SafeGuardMessagingService.kt - FCM handling
class SafeGuardMessagingService : FirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) {
        if (message.data["type"] == "safeguard_config_update") {
            // Trigger immediate sync
            val workRequest = OneTimeWorkRequestBuilder<SafeGuardSyncWorker>()
                .build()
            
            WorkManager.getInstance(applicationContext)
                .enqueue(workRequest)
        }
    }
    
    override fun onNewToken(token: String) {
        // Send token to backend
        lifecycleScope.launch {
            try {
                APIClient.registerFCMToken(token)
            } catch (e: Exception) {
                android.util.Log.e("SafeGuard", "Failed to register FCM token", e)
            }
        }
    }
}

// Data models
data class SafeGuardConfiguration(
    val userId: String = "",
    val enabled: Boolean = false,
    val blockAdultContent: Boolean = true,
    val blockDatingApps: Boolean = true,
    val blockSocialMedia: Boolean = false,
    val restrictCalls: Boolean = false,
    val restrictMessaging: Boolean = false,
    val preventAppInstall: Boolean = true,
    val scheduleEnabled: Boolean = false,
    val scheduleStart: String? = null,
    val scheduleEnd: String? = null,
    val customBlockedSites: List<String> = emptyList(),
    val customBlockedApps: List<String> = emptyList(),
    val version: Int = 1
)

data class DeviceInfo(
    val deviceId: String,
    val deviceName: String,
    val deviceType: String,
    val deviceModel: String,
    val osVersion: String,
    val fcmToken: String
)

data class Contact(
    val id: String,
    val name: String,
    val phone: String,
    val relationship: String
)
```

---

## Testing & QA

### Test Scenarios

#### 1. Single Device Tests
```
✓ Enable SafeGuard on iOS device
✓ Verify adult content is blocked
✓ Verify dating apps are hidden
✓ Verify approved contacts can be called
✓ Verify non-approved contacts are blocked
✓ Disable SafeGuard (with partner auth)
✓ Verify restrictions are removed
```

#### 2. Multi-Device Tests
```
✓ Enable SafeGuard on Device A
✓ Verify Device B receives sync within 30 seconds
✓ Verify restrictions apply on Device B
✓ Update configuration on Device A
✓ Verify Device B receives update
✓ Disable SafeGuard on Device A
✓ Verify Device B removes restrictions
```

#### 3. Cross-Platform Tests
```
✓ Enable SafeGuard on iOS
✓ Verify Android device syncs
✓ Update config on Android
✓ Verify iOS device syncs
✓ Test iOS → Android sync latency
✓ Test Android → iOS sync latency
```

#### 4. Offline Tests
```
✓ Enable SafeGuard while offline
✓ Go online - verify sync happens
✓ Update config while Device B offline
✓ Device B comes online - verify sync
✓ Test queue handling for offline devices
```

#### 5. Edge Cases
```
✓ User has 10+ devices
✓ Device factory reset
✓ User logs out and back in
✓ App reinstall
✓ iOS Screen Time already enabled by parent
✓ Android device admin already claimed
✓ Push notification fails - fallback to polling
```

### Automated Testing

```typescript
// test/safeguard.test.ts
import { describe, it, expect, beforeEach } from 'vitest';
import SafeGuardSyncService from '../src/services/SafeGuardSyncService';

describe('SafeGuard Sync Service', () => {
  let service: SafeGuardSyncService;
  let testUserId: string;
  
  beforeEach(async () => {
    service = new SafeGuardSyncService();
    testUserId = 'test-user-123';
  });
  
  it('should sync configuration to all devices', async () => {
    // Register 3 test devices
    const devices = await Promise.all([
      registerTestDevice(testUserId, 'ios'),
      registerTestDevice(testUserId, 'android'),
      registerTestDevice(testUserId, 'ios')
    ]);
    
    // Update configuration
    const config = {
      enabled: true,
      blockAdultContent: true,
      blockDatingApps: true
    };
    
    await service.updateConfiguration(testUserId, config);
    
    // Wait for sync
    await new Promise(resolve => setTimeout(resolve, 5000));
    
    // Verify all devices received sync
    const syncStatus = await service.getSyncStatus(testUserId);
    
    expect(syncStatus.length).toBe(3);
    expect(syncStatus.every(d => d.lastSyncLog.status === 'success')).toBe(true);
  });
  
  it('should handle offline devices gracefully', async () => {
    // Register device
    const device = await registerTestDevice(testUserId, 'ios');
    
    // Mark device as offline
    await markDeviceOffline(device.id);
    
    // Update configuration
    await service.updateConfiguration(testUserId, { enabled: true });
    
    // Verify sync was queued
    const syncStatus = await service.getSyncStatus(testUserId);
    expect(syncStatus[0].lastSyncLog.status).toBe('pending');
    
    // Mark device as online
    await markDeviceOnline(device.id);
    
    // Trigger sync
    await service.syncToDevice(device.id);
    
    // Verify sync succeeded
    const updatedStatus = await service.getSyncStatus(testUserId);
    expect(updatedStatus[0].lastSyncLog.status).toBe('success');
  });
});
```

---

## Next Steps for Ana

### Immediate Actions (This Week)

1. **Review this Document**
   - Understand the architecture
   - Note any questions or concerns
   - Identify potential challenges

2. **Set Up Development Environment**
   - iOS: Xcode 15+ with iOS 17 SDK
   - Android: Android Studio with API level 29+
   - Backend: Node.js 18+, PostgreSQL 14+

3. **Create Development Plan**
   - Break down Phase 1 into tickets
   - Estimate time for each ticket
   - Identify dependencies

4. **Proof of Concept**
   - Build basic iOS Screen Time integration
   - Test on one device
   - Verify blocking works

### Week 1 Deliverables

- [ ] iOS project with Screen Time framework integrated
- [ ] Basic content blocking (hardcoded domain list)
- [ ] User can toggle SafeGuard on/off
- [ ] App logs restriction events

### Questions to Answer

1. Do we want to use Family Sharing or MDM for iOS?
   - **Recommendation**: Family Sharing for consumer app, MDM for clinical/court-ordered

2. Should we support macOS/iPadOS in Phase 1?
   - **Recommendation**: Yes for iPadOS (same codebase), defer macOS to Phase 3

3. How do we handle users who already have Screen Time configured?
   - **Recommendation**: Detect and merge configurations, don't override

4. What's the maximum number of devices per user?
   - **Recommendation**: 10 devices (practical limit)

5. How long should we wait before marking a device as "inactive"?
   - **Recommendation**: 30 days of no sync

---

## Conclusion

This specification provides a complete roadmap for implementing cross-device SafeGuard Mode using native Apple and Google frameworks. The key to success is:

1. **Start Simple**: Get it working on one device first
2. **Incremental Complexity**: Add multi-device sync once single-device is solid
3. **Native Integration**: Use Screen Time and Digital Wellbeing for maximum effectiveness
4. **User Consent**: Always be transparent about what we're doing
5. **Fail Gracefully**: Handle offline devices, sync failures, and edge cases

The implementation is technically challenging but absolutely achievable with the frameworks available. The result will be a truly unique feature that doesn't exist in any other recovery app.

---

**Ready to build this, Ana?** 🛡️

Questions? Reach out to Bleu or the team.

**Document Version**: 2.0  
**Last Updated**: January 28, 2026  
**Status**: Ready for Implementation