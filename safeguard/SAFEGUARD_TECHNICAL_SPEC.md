# SafeGuard Mode - Technical Implementation Guide

## Executive Summary

SafeGuard Mode is a comprehensive digital restriction and accountability system that allows SOBERSYNQ users to voluntarily lock down device capabilities during vulnerable recovery periods. Controls are managed by designated Accountability Partners with progressive restriction easing based on clean time milestones.

## Feature Overview

### Core Functionality

1. **User-Controlled Restrictions** (Toggleable)
   - Block adult content websites and apps
   - Restrict calling/messaging to pre-approved contacts only
   - Block specific app categories (dating, social media, etc.)
   - Prevent new app installations
   - Time-based restrictions (e.g., 6 PM - 6 AM nightly)
   - Custom web page blocking

2. **Accountability Partner Dashboard**
   - Third-party passcode control
   - Real-time bypass attempt alerts
   - Remote restriction adjustment
   - Compliance history viewing
   - Emergency override approval/denial

3. **Progressive Restriction System**
   - **0-30 days**: Maximum restrictions
   - **30-90 days**: Gradual easing
   - **90+ days**: Further unlocking with partner approval
   - Addiction-specific profiles (substance use vs. sex addiction)

4. **Emergency Override System**
   - 15-30 minute mandatory waiting period
   - Automatic accountability partner notification
   - Required sponsor/therapist check-in
   - Full audit trail

## Technical Architecture

### Platform Requirements

#### iOS Implementation
- **Framework**: Screen Time API (iOS 13.4+)
- **Key Capabilities**:
  - `FamilyControls` framework for device restrictions
  - `ManagedSettings` for app/website blocking
  - `DeviceActivity` for usage monitoring
  - `AuthenticationServices` for accountability partner verification

#### Android Implementation
- **Framework**: Digital Wellbeing API / Work Profile
- **Key Capabilities**:
  - `DevicePolicyManager` for restrictions
  - `UsageStatsManager` for monitoring
  - `AppRestrictionManager` for content filtering
  - Custom MDM (Mobile Device Management) integration

### Data Models

```typescript
// User Profile
interface UserProfile {
  id: string;
  name: string;
  cleanDays: number;
  soberDate: Date;
  addiction: 'substance' | 'sex' | 'gambling' | 'other';
  accountabilityPartner: AccountabilityPartner;
  restrictionLevel: 'maximum' | 'moderate' | 'minimal';
}

// Accountability Partner
interface AccountabilityPartner {
  id: string;
  name: string;
  email: string;
  phone: string;
  role: 'sponsor' | 'therapist' | 'family' | 'friend';
  verified: boolean;
  passcode: string; // Encrypted
}

// SafeGuard Configuration
interface SafeGuardConfig {
  userId: string;
  enabled: boolean;
  blockAdultContent: boolean;
  blockDatingApps: boolean;
  blockSocialMedia: boolean;
  blockGambling: boolean;
  restrictCalls: boolean;
  restrictMessaging: boolean;
  preventAppInstall: boolean;
  scheduleEnabled: boolean;
  scheduleStart: string; // HH:mm format
  scheduleEnd: string;
  approvedContacts: ApprovedContact[];
  blockedCategories: string[];
  customBlockedSites: string[];
  customBlockedApps: string[];
}

// Approved Contact
interface ApprovedContact {
  id: string;
  name: string;
  phone: string;
  relationship: string;
  priority: number; // For emergency ordering
}

// Activity Log
interface ActivityLog {
  id: string;
  userId: string;
  timestamp: Date;
  type: 'block' | 'restrict' | 'allow' | 'override_request' | 'override_approved' | 'override_denied' | 'config_change';
  action: string;
  severity: 'low' | 'medium' | 'high' | 'critical';
  metadata?: Record<string, any>;
}

// Override Request
interface OverrideRequest {
  id: string;
  userId: string;
  reason: string;
  timestamp: Date;
  status: 'pending' | 'approved' | 'denied' | 'expired';
  waitMinutes: number;
  approvedBy?: string;
  approvalTimestamp?: Date;
}
```

### API Endpoints

```typescript
// Configuration Management
POST   /api/safeguard/config          // Create/update config
GET    /api/safeguard/config/:userId  // Get user config
PATCH  /api/safeguard/config/:userId  // Update specific settings

// Accountability Partner
POST   /api/safeguard/partner/invite  // Invite accountability partner
POST   /api/safeguard/partner/verify  // Verify partner (2FA)
GET    /api/safeguard/partner/:userId // Get partner info
PATCH  /api/safeguard/partner/:userId // Update partner settings

// Activity Monitoring
GET    /api/safeguard/activity/:userId          // Get activity log
GET    /api/safeguard/activity/:userId/stats    // Get statistics
POST   /api/safeguard/activity/:userId          // Log new activity

// Override System
POST   /api/safeguard/override/request          // Request emergency override
GET    /api/safeguard/override/:requestId       // Get override status
POST   /api/safeguard/override/:requestId/approve // Partner approves
POST   /api/safeguard/override/:requestId/deny    // Partner denies

// Progressive Restrictions
GET    /api/safeguard/restrictions/:userId      // Get current restriction level
POST   /api/safeguard/restrictions/:userId/calculate // Recalculate based on clean time

// Approved Contacts
POST   /api/safeguard/contacts                  // Add approved contact
GET    /api/safeguard/contacts/:userId          // Get all contacts
DELETE /api/safeguard/contacts/:contactId       // Remove contact
PATCH  /api/safeguard/contacts/:contactId       // Update contact
```

### Integration Points

#### 1. Celion Oracle Integration
```typescript
// Celion monitors user state and can trigger restriction adjustments
interface CelionRestrictionRecommendation {
  userId: string;
  timestamp: Date;
  reasoning: string;
  recommendedChanges: {
    increaseRestrictions: boolean;
    categories: string[];
    duration: 'temporary' | 'until_partner_review';
  };
  riskScore: number; // 0-100
}

// API: POST /api/celion/safeguard/recommend
```

#### 2. Wearable Data Integration
```typescript
// Biometric triggers for automatic restriction tightening
interface BiometricTrigger {
  userId: string;
  timestamp: Date;
  metrics: {
    heartRateElevated: boolean;
    stressLevel: number; // 0-100
    sleepDeprivation: boolean;
  };
  action: 'tighten_restrictions' | 'alert_partner' | 'both';
}

// API: POST /api/wearables/safeguard/trigger
```

#### 3. Evening Reflection Integration
```typescript
// Add SafeGuard questions to Evening Reflection
interface SafeGuardReflectionQuestions {
  didRestrictionsHelp: boolean;
  challengingMoments: string[];
  bypassTemptations: number; // 0-10 scale
  partnerSupportNeeded: boolean;
}

// API: POST /api/reflection/safeguard
```

#### 4. Court Compliance Integration
```typescript
// Document restriction adherence for legal reporting
interface ComplianceReport {
  userId: string;
  reportPeriod: { start: Date; end: Date };
  totalBlocks: number;
  complianceRate: number; // percentage
  violations: ActivityLog[];
  overrideRequests: number;
  overrideApprovals: number;
}

// API: GET /api/compliance/safeguard/:userId
```

## Implementation Phases

### Phase 1: MVP (Beta Launch - Jan 2, 2026)
**Timeline**: 4-5 weeks

**Features**:
- Basic restriction configuration (block categories)
- Accountability partner setup (email/SMS verification)
- Simple activity logging
- iOS Screen Time API integration
- Emergency override system (basic)
- User dashboard (view restrictions)

**Deliverables**:
- iOS app with Screen Time integration
- Backend API for config management
- Basic partner dashboard
- Activity logging system

### Phase 2: Enhanced Features (Public Launch - Feb 14, 2026)
**Timeline**: 5-6 weeks

**Features**:
- Android implementation (Digital Wellbeing)
- Progressive restriction system
- Celion integration (basic recommendations)
- Advanced activity analytics
- Partner mobile app
- Time-based scheduling
- Custom blocked sites/apps

**Deliverables**:
- Android app
- Enhanced partner dashboard
- Analytics system
- Celion integration

### Phase 3: Full Integration (Post-Launch)
**Timeline**: 6-8 weeks

**Features**:
- Wearable integration (biometric triggers)
- Court compliance reporting
- Evening Reflection integration
- ML-based risk prediction
- Advanced bypass detection
- Multi-partner support
- Family sharing features

**Deliverables**:
- Complete integration suite
- ML models
- Compliance reporting
- Advanced monitoring

## Security Considerations

### 1. Passcode Management
- Accountability partner passcode must be encrypted (AES-256)
- Never store in plaintext
- Use secure key derivation (PBKDF2 with 100,000+ iterations)
- Implement rate limiting on passcode attempts

### 2. Bypass Prevention
```typescript
// Detection mechanisms
interface BypassDetection {
  appUninstallDetection: boolean;
  factoryResetDetection: boolean;
  developerModeDetection: boolean;
  vpnDetection: boolean;
  timeChangeDetection: boolean;
}

// Response actions
interface BypassResponse {
  alertPartner: boolean;
  lockAccount: boolean;
  requireReenrollment: boolean;
  flagForReview: boolean;
}
```

### 3. Data Privacy
- Activity logs should be encrypted at rest
- PII must be pseudonymized in analytics
- Implement GDPR/CCPA compliance
- User consent for monitoring
- Partner access audit trail

### 4. Communication Security
- Use end-to-end encryption for partner notifications
- Implement certificate pinning for API calls
- Use Firebase Cloud Messaging for push notifications
- Verify webhook signatures

## Testing Requirements

### 1. Unit Tests
- Config CRUD operations
- Progressive restriction calculations
- Activity logging
- Override request workflow
- Contact management

### 2. Integration Tests
- iOS Screen Time API
- Android Digital Wellbeing
- Celion recommendations
- Push notifications
- Database operations

### 3. E2E Tests
```typescript
// Critical user flows
const e2eTests = [
  'User enables SafeGuard with partner',
  'User attempts to access blocked content',
  'User requests emergency override',
  'Partner approves/denies override',
  'Progressive restrictions ease at 30 days',
  'Celion triggers restriction increase',
  'User reaches 90-day milestone',
  'Partner updates configuration',
  'User attempts bypass (detected)',
  'Court compliance report generation'
];
```

### 4. Security Tests
- Penetration testing (bypass attempts)
- Passcode brute force protection
- API authentication/authorization
- Encrypted storage validation
- Network security (MITM protection)

## Performance Requirements

### Response Times
- Config updates: < 500ms
- Activity logging: < 200ms
- Override requests: < 1s
- Partner notifications: < 3s (push)
- Dashboard loading: < 2s

### Scalability
- Support 100,000+ concurrent users
- Handle 1M+ activity logs per day
- Process 10,000+ override requests per hour
- Store 1+ year of activity history per user

### Reliability
- 99.9% uptime SLA
- Zero data loss for activity logs
- Failover for critical notifications
- Backup accountability partner contacts

## Monitoring & Analytics

### Key Metrics
```typescript
interface SafeGuardMetrics {
  // User metrics
  totalActiveUsers: number;
  restrictionLevelsDistribution: Record<string, number>;
  avgComplianceRate: number;
  
  // Activity metrics
  dailyBlocks: number;
  blocksByCategory: Record<string, number>;
  bypassAttempts: number;
  overrideRequestRate: number;
  
  // Partner metrics
  avgResponseTime: number; // For override approvals
  partnerEngagementRate: number;
  
  // System metrics
  apiLatency: number;
  errorRate: number;
  pushDeliveryRate: number;
}
```

### Alerts
- Unusual bypass attempts (> 10 per hour)
- Override request spike
- API error rate > 1%
- Push notification failures
- Partner non-response (> 24 hours)

## Documentation Deliverables

### For Users
1. Setup guide (with screenshots)
2. FAQ (common scenarios)
3. Troubleshooting guide
4. Privacy policy (SafeGuard-specific)

### For Accountability Partners
1. Partner onboarding guide
2. Dashboard user manual
3. Best practices for restriction management
4. Emergency procedures

### For Developers
1. API documentation (OpenAPI spec)
2. SDK documentation (iOS/Android)
3. Integration guides (Celion, wearables, etc.)
4. Deployment procedures
5. Troubleshooting runbook

## Risk Mitigation

### Technical Risks
| Risk | Impact | Mitigation |
|------|--------|------------|
| User factory resets device | High | Immediate partner notification, require video call re-enrollment |
| API downtime during override | Critical | Local override queue, retry mechanism, SMS fallback |
| Screen Time API limitations | Medium | Supplement with device admin APIs, custom MDM |
| Android fragmentation | High | Support Android 10+, provide fallback for unsupported devices |
| Partner non-response | High | Multiple partner support, escalation to therapist/sponsor |

### User Experience Risks
| Risk | Impact | Mitigation |
|------|--------|------------|
| Too restrictive (user frustration) | Medium | Progressive easing, clear milestone communication |
| Too lenient (ineffective) | High | Celion recommendations, partner adjustment capability |
| Emergency access delays | Critical | Optimize override workflow, reduce wait time for verified emergencies |
| Partner availability | Medium | Multiple partner support, automated escalation |

## Success Metrics

### Launch Goals (90 Days Post-Launch)
- 1,000+ active SafeGuard users
- 85%+ user retention rate
- 95%+ compliance rate
- 4.5+ star rating (user feedback)
- 90%+ partner satisfaction
- <5% bypass success rate

### Long-term Goals (1 Year)
- 10,000+ active users
- 90%+ user retention
- 98%+ compliance rate
- Integration with 50+ treatment centers
- Court acceptance in 10+ states
- Published efficacy study

## Competitive Differentiation

### vs. Other Accountability Apps
1. **Deeper Integration**: Native OS-level restrictions (not just app-based)
2. **Progressive System**: Automatic easing based on recovery milestones
3. **AI Enhancement**: Celion predictive recommendations
4. **Biometric Integration**: Wearable data for real-time adjustment
5. **Court Compliance**: Built for legal reporting requirements
6. **Recovery-Focused**: Designed specifically for addiction recovery (not parental control)

### vs. iOS Screen Time / Android Digital Wellbeing
1. **Third-Party Control**: Partner manages passcode
2. **Accountability**: Real-time notifications and oversight
3. **Recovery Context**: Integration with 12-Step, therapy, court compliance
4. **Emergency System**: Structured override process
5. **Progressive**: Restrictions adapt to recovery progress
6. **Community**: Connected to SOBERSYNQ ecosystem

## Next Steps

### Immediate Actions (This Week)
1. [ ] Review and approve feature specification
2. [ ] Finalize feature name (SafeGuard Mode vs. alternatives)
3. [ ] Create detailed iOS development tickets
4. [ ] Set up development environment for Screen Time API
5. [ ] Design database schema
6. [ ] Create API endpoint specifications

### Week 2
1. [ ] Begin iOS Screen Time integration
2. [ ] Implement backend API (config management)
3. [ ] Create accountability partner invitation system
4. [ ] Design user dashboard UI
5. [ ] Set up activity logging infrastructure

### Week 3-4
1. [ ] Complete MVP iOS implementation
2. [ ] Partner dashboard development
3. [ ] Emergency override system
4. [ ] Internal testing and QA
5. [ ] Security audit

### Week 5-6
1. [ ] Beta testing with select users
2. [ ] Bug fixes and refinements
3. [ ] Documentation completion
4. [ ] Performance optimization
5. [ ] Final security review

## Questions for Team Discussion

1. **iOS Priority**: Should we focus exclusively on iOS for beta launch, or parallel-develop Android?
   - Recommendation: iOS first (70% of recovery community), Android for public launch

2. **Passcode Storage**: Where should accountability partner passcode be stored?
   - Recommendation: Backend with encryption, not on device

3. **Override Wait Time**: 15 minutes vs. 30 minutes mandatory wait?
   - Recommendation: 30 minutes (research-backed "urge surfing" duration)

4. **Premium Tier**: Should SafeGuard be premium-only or available in base tier?
   - Recommendation: Premium feature, but basic blocking in base tier

5. **Court Compliance**: What format should compliance reports take?
   - Recommendation: PDF with digital signature, following HIPAA guidelines

## Appendix A: Alternative Feature Names

1. **SafeGuard Mode** ⭐ (Recommended)
2. Clean Circle
3. Digital Sentinel
4. Recovery Shield
5. Guardian Protocol

**Recommendation Rationale**: "SafeGuard Mode" is:
- Professional and non-stigmatizing
- Clear about function (safety/guarding)
- "Mode" implies temporary/toggleable state
- Short and memorable
- Works well in UI ("SafeGuard Active", "Enter SafeGuard", etc.)

## Appendix B: Code Examples

### iOS Screen Time Integration
```swift
import FamilyControls
import ManagedSettings

class SafeGuardManager {
    let authCenter = AuthorizationCenter.shared
    let settings = ManagedSettingsStore()
    
    func requestAuthorization() async throws {
        try await authCenter.requestAuthorization(for: .individual)
    }
    
    func blockAdultContent() {
        // Block web content categories
        settings.webContent.blockedByFilter = .all
        settings.webContent.filterStrength = .strict
        
        // Block specific websites
        settings.shield.webDomains = [
            WebDomain(domain: "pornhub.com"),
            WebDomain(domain: "xvideos.com")
            // ... more domains
        ]
    }
    
    func blockDatingApps() {
        // Block specific app categories
        settings.shield.applicationCategories = .specific([
            .dating, .socialNetworking
        ])
        
        // Block specific apps
        let datingApps: Set<ApplicationToken> = [
            // Tinder, Grindr, Bumble tokens
        ]
        settings.shield.applications = datingApps
    }
    
    func restrictCommunication(approvedContacts: [String]) {
        // Restrict calls to approved numbers
        settings.communication.allowedContacts = approvedContacts
        settings.communication.allowCallsFrom = .specific(approvedContacts)
    }
}
```

### Android Work Profile Implementation
```kotlin
class SafeGuardManager(private val context: Context) {
    private val dpm: DevicePolicyManager = 
        context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
    
    fun blockAdultContent() {
        // Set up content filtering
        val filter = UserRestrictions.Builder()
            .setUserRestriction(UserManager.DISALLOW_CONFIG_PRIVATE_DNS, true)
            .build()
        
        // Block specific websites via DNS filtering
        val blockedDomains = listOf(
            "pornhub.com",
            "xvideos.com"
            // ... more domains
        )
        
        // Apply web content filter
        dpm.setAlwaysOnVpnPackage(
            adminComponentName,
            "com.sobersynq.contentfilter",
            true
        )
    }
    
    fun blockDatingApps() {
        // Suspend specific applications
        val datingApps = listOf(
            "com.tinder",
            "com.grindr.android",
            "com.bumble.app"
        )
        
        datingApps.forEach { packageName ->
            dpm.setApplicationHidden(
                adminComponentName,
                packageName,
                true
            )
        }
    }
    
    fun restrictCalls(approvedContacts: List<String>) {
        // Set up call restrictions
        dpm.addUserRestriction(
            adminComponentName,
            UserManager.DISALLOW_OUTGOING_CALLS
        )
        
        // Whitelist approved numbers
        val bundle = Bundle()
        bundle.putStringArray("allowed_contacts", approvedContacts.toTypedArray())
        dpm.setApplicationRestrictions(
            adminComponentName,
            context.packageName,
            bundle
        )
    }
}
```

---

**Document Version**: 1.0  
**Last Updated**: January 27, 2026  
**Authors**: SOBERSYNQ Development Team  
**Next Review**: February 1, 2026