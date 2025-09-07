# RevenueCat Setup Guide for HairStyl

## Current Issues

Based on the debug logs, your RevenueCat integration has the following issues:

1. **Products have MISSING_METADATA status** in App Store Connect
2. **No StoreKit configuration file** for testing
3. **Products not approved** for sale

## Step-by-Step Fix Guide

### 1. Fix App Store Connect Product Configuration

#### A. Add Product Metadata
1. Go to [App Store Connect](https://appstoreconnect.apple.com)
2. Navigate to your app → Features → In-App Purchases
3. Select each product (`com.hairstyl.weekly` and `com.hairstyl.yearly`)
4. Add the following required metadata:

**For Weekly Subscription (`com.hairstyl.weekly`):**
- **Display Name**: "Weekly Premium"
- **Description**: "Weekly access to all premium features including AI hairstyle recommendations, unlimited styles, and priority support"
- **Review Information**: Add detailed description for App Review team
- **Pricing**: Set to $4.99/week

**For Yearly Subscription (`com.hairstyl.yearly`):**
- **Display Name**: "Yearly Premium"
- **Description**: "Yearly access to all premium features with significant savings. Includes AI hairstyle recommendations, unlimited styles, and priority support"
- **Review Information**: Add detailed description for App Review team
- **Pricing**: Set to $39.99/year

#### B. Submit for Review
1. After adding metadata, submit both products for review
2. Wait for Apple's approval (usually 24-48 hours)
3. Products will change status from "MISSING_METADATA" to "Ready to Submit"

### 2. Configure StoreKit Configuration for Testing

#### A. Add Configuration File to Xcode
1. In Xcode, right-click on your project
2. Select "Add Files to HairStyl"
3. Choose the `Configuration.storekit` file from `HairStyl/Resources/`
4. Make sure it's added to your app target

#### B. Enable StoreKit Testing
1. In Xcode, go to Product → Scheme → Edit Scheme
2. Select "Run" scheme
3. Go to "Options" tab
4. Under "StoreKit Configuration", select your `Configuration.storekit` file
5. Click "Close"

### 3. Update RevenueCat Dashboard

#### A. Verify Product IDs
1. Go to [RevenueCat Dashboard](https://app.revenuecat.com)
2. Navigate to your project → Products
3. Ensure these product IDs are configured:
   - `com.hairstyl.weekly`
   - `com.hairstyl.yearly`

#### B. Create Offerings
1. Go to "Offerings" section
2. Create a "Default" offering
3. Add both products to the offering:
   - `com.hairstyl.weekly` as "Weekly"
   - `com.hairstyl.yearly` as "Yearly"

### 4. Test the Integration

#### A. Test with StoreKit Configuration
1. Run your app in Xcode with StoreKit configuration enabled
2. The app should now load packages successfully
3. Test purchases (they won't charge real money in test mode)

#### B. Test with Sandbox
1. Create a sandbox test user in App Store Connect
2. Sign out of your Apple ID on the device
3. Sign in with the sandbox test user
4. Test purchases (they won't charge real money)

### 5. Production Deployment

#### A. Submit App for Review
1. Once products are approved in App Store Connect
2. Submit your app for review
3. Include detailed information about your subscription features

#### B. Monitor RevenueCat Dashboard
1. Check the RevenueCat dashboard for any configuration warnings
2. Monitor purchase events and customer data
3. Set up webhooks if needed

## Troubleshooting

### Common Issues

1. **"No active account" errors**: This is normal in simulator/testing
2. **Configuration errors**: Usually resolved by adding product metadata
3. **Products not loading**: Check that product IDs match exactly between RevenueCat and App Store Connect

### Debug Commands

Add these to your RevenueCat service for better debugging:

```swift
// Enable detailed logging
Purchases.logLevel = .debug

// Check product availability
let offerings = try await Purchases.shared.offerings()
print("Available offerings: \(offerings.all.keys)")
```

### Support Resources

- [RevenueCat Documentation](https://docs.revenuecat.com/)
- [App Store Connect Help](https://help.apple.com/app-store-connect/)
- [StoreKit Testing Guide](https://developer.apple.com/documentation/storekit/in-app_purchase/testing_in-app_purchases_in_xcode)

## Next Steps

1. **Immediate**: Add product metadata in App Store Connect
2. **Short-term**: Test with StoreKit configuration
3. **Long-term**: Submit for review and monitor production metrics

## Notes

- The StoreKit configuration file (`Configuration.storekit`) is already created in your project
- The RevenueCat service has been updated with better error handling
- The PaywallView now shows a helpful error message when packages aren't available
- All changes are backward compatible and won't break existing functionality 