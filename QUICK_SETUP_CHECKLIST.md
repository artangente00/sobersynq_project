# 🚀 Quick Subscription Setup Checklist

## App Store Connect Configuration

### ✅ Step 1: Create Subscription Group
- [ ] Go to App Store Connect → Your App → Features → Subscriptions
- [ ] Click "+" to create new subscription group
- [ ] Name: "SoberSynq Premium"
- [ ] Reference Name: "sober_synq_premium"

### ✅ Step 2: Create Monthly Subscription
- [ ] Add new subscription to the group
- [ ] **Product ID**: `sober_synq_monthly_premium` ⚠️ **EXACT MATCH REQUIRED**
- [ ] **Reference Name**: "Monthly Premium Subscription"
- [ ] **Duration**: 1 Month
- [ ] **Price**: $20.00 USD

### ✅ Step 3: Add Localization
- [ ] **Display Name**: "Monthly Premium"
- [ ] **Description**: "Unlock premium feature unlimited oracle chat"

### ✅ Step 4: Configure Subscription Settings
- [ ] **Auto-Renewable**: ✅ Enabled
- [ ] **Trial Period**: None (or configure as needed)
- [ ] **Introductory Price**: None (or configure as needed)
- [ ] **Subscription Group**: SoberSynq Premium

### ✅ Step 5: App Configuration
- [ ] Ensure "Paid Applications Agreement" is signed
- [ ] Complete tax and banking information
- [ ] Set up app for in-app purchases

## Testing Setup

### ✅ Step 6: Create Sandbox Testers
- [ ] Go to Users and Access → Sandbox Testers
- [ ] Create test account with valid email
- [ ] Use test account on device (sign out of production Apple ID)

### ✅ Step 7: Test Subscription Flow
- [ ] Test purchase flow
- [ ] Test subscription restoration
- [ ] Test subscription expiry
- [ ] Test error handling

## Code Verification

### ✅ Step 8: Verify Product ID Match
The code is already configured with:
```dart
static const String _monthlyProductId = 'sober_synq_monthly_premium';
```

**⚠️ CRITICAL**: The Product ID in App Store Connect MUST exactly match this string.

## Common Issues & Solutions

### ❌ "Products not found" Error
- **Cause**: Product ID mismatch
- **Solution**: Verify Product ID in App Store Connect matches `sober_synq_monthly_premium`

### ❌ Purchase Fails
- **Cause**: Not using sandbox account
- **Solution**: Sign out of production Apple ID, use sandbox test account

### ❌ Subscription Not Restoring
- **Cause**: Wrong Apple ID or no previous purchases
- **Solution**: Ensure same Apple ID used for purchase and restoration

## Ready for Testing

Once you complete the App Store Connect setup:

1. **Build and run** the app on a physical device
2. **Sign out** of your production Apple ID
3. **Use sandbox test account** to test purchases
4. **Test the subscription flow** in the profile screen

## Production Deployment

After successful testing:
1. **Submit for App Store review**
2. **Include subscription terms** in app description
3. **Test with App Store review team** if needed
4. **Monitor subscription metrics** in App Store Connect

---

**Need Help?** Check the detailed `SUBSCRIPTION_SETUP.md` file for comprehensive instructions.
