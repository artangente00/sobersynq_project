# iOS Subscription Setup Guide

This guide will help you set up the monthly subscription for SoberSynq in App Store Connect.

## Product Configuration

### 1. Create Subscription Product in App Store Connect

1. **Log into App Store Connect**
   - Go to [App Store Connect](https://appstoreconnect.apple.com)
   - Select your app

2. **Create Subscription Group**
   - Go to "Features" → "In-App Purchases"
   - Click "+" to create a new subscription group
   - Name: "SoberSynq Premium"
   - Reference Name: "sober_synq_premium"

3. **Create Monthly Subscription**
   - Product ID: `sober_synq_monthly_premium`
   - Reference Name: "Monthly Premium Subscription"
   - Subscription Duration: 1 Month
   - Price: $20.00 USD
   - Localized Display Name: "Monthly Premium"
   - Localized Description: "Unlock all premium features including unlimited gratitude posts, advanced analytics, and exclusive content."

### 2. App Store Connect Configuration

#### Subscription Details:
- **Product ID**: `sober_synq_monthly_premium`
- **Type**: Auto-Renewable Subscription
- **Duration**: 1 Month
- **Price**: $20.00 USD
- **Trial Period**: None (or configure as needed)
- **Introductory Price**: None (or configure as needed)

#### Localization:
- **English (US)**:
  - Display Name: "Monthly Premium"
  - Description: "Unlock premium feature unlimited oracle chat"

### 3. App Configuration

#### Info.plist Requirements:
Add the following to your `ios/Runner/Info.plist`:

```xml
<key>NSInAppPurchaseUsageDescription</key>
<string>This app uses in-app purchases to provide premium subscription features.</string>
```

#### App Store Connect Agreement:
- Ensure you have signed the "Paid Applications Agreement"
- Complete tax and banking information
- Set up your app for in-app purchases

### 4. Testing

#### Sandbox Testing:
1. Create sandbox test accounts in App Store Connect
2. Sign out of your Apple ID on the device
3. Use sandbox account to test purchases
4. Test subscription flow, restoration, and cancellation

#### Test Scenarios:
- [ ] Successful subscription purchase
- [ ] Subscription restoration
- [ ] Subscription expiration
- [ ] Subscription renewal
- [ ] Subscription cancellation
- [ ] Error handling (network issues, payment failures)

### 5. Code Integration

The subscription system is already integrated with the following features:

#### SubscriptionService Features:
- ✅ Monthly subscription purchase ($20/month)
- ✅ Auto-renewal handling
- ✅ Purchase restoration
- ✅ Subscription status tracking
- ✅ Local storage of subscription data
- ✅ Real-time subscription updates

#### UI Integration:
- ✅ Premium status indicator in profile
- ✅ Subscription expiry date display
- ✅ Loading states during purchase
- ✅ Success/error notifications
- ✅ Restore purchases functionality

### 6. Production Deployment

#### Before Release:
1. Test thoroughly in sandbox environment
2. Verify all subscription flows work correctly
3. Test on multiple devices and iOS versions
4. Ensure proper error handling
5. Test subscription restoration on new devices

#### App Store Review:
- Provide clear subscription terms
- Include subscription management instructions
- Ensure compliance with App Store guidelines
- Test with App Store review team if needed

### 7. Monitoring and Analytics

#### Track These Metrics:
- Subscription conversion rate
- Subscription retention rate
- Revenue per user
- Subscription cancellation rate
- Restore purchase usage

#### App Store Connect Analytics:
- Monitor subscription performance
- Track revenue and user engagement
- Analyze subscription lifecycle events

## Troubleshooting

### Common Issues:

1. **"Products not found" error**
   - Verify product ID matches App Store Connect
   - Ensure app is properly configured for in-app purchases
   - Check that products are approved and available

2. **Purchase fails**
   - Verify sandbox account is properly set up
   - Check device is signed out of production Apple ID
   - Ensure test account has valid payment method

3. **Restore purchases not working**
   - Verify user is signed in with correct Apple ID
   - Check that purchases were made with same Apple ID
   - Ensure proper error handling in restore flow

### Support:
- Apple Developer Documentation: [In-App Purchase](https://developer.apple.com/in-app-purchase/)
- App Store Connect Help: [Subscriptions](https://help.apple.com/app-store-connect/)

## Security Notes

- Never store sensitive subscription data locally
- Always validate receipts with Apple's servers in production
- Implement proper error handling for all purchase flows
- Use secure storage for subscription status
- Implement proper subscription validation

---

**Note**: This subscription system is configured for iOS only. Android implementation would require Google Play Billing integration.
