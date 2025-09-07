import Foundation
import RevenueCat
import Combine

// MARK: - Custom Types
enum RevenueCatPurchaseResult {
    case success
    case cancelled
    case failed(Error)
}

enum RevenueCatRestoreResult {
    case success
    case nothingToRestore
    case failed(Error)
}

enum RevenueCatServiceError: Error {
    case purchaseNotActive
}

// MARK: - RevenueCat Service
@MainActor
class RevenueCatService: NSObject, ObservableObject {
    
    // MARK: - Published Properties
    @Published var isSubscribed = false
    @Published var currentSubscription: String? = nil
    @Published var availablePackages: [Package] = []
    @Published var isLoading = false
    @Published var customerInfo: CustomerInfo?
    
    // MARK: - Constants
    private let entitlementID = "Premium"
    private let weeklyProductID = "com.hairstyl.weekly"
    private let yearlyProductID = "com.hairstyl.yearly"
    
    // MARK: - Singleton
    static let shared = RevenueCatService()
    
    private override init() {
        super.init()
        setupRevenueCat()
        setupDelegates()
    }
    
    // MARK: - Setup Methods
    private func setupRevenueCat() {
        // Enable debug logs for development
        Purchases.logLevel = .debug
        
        // Configure RevenueCat
        Purchases.configure(withAPIKey: "appl_mqGYmyVoneBEsYAmYIUezfJXpOy")
        
        // Set up delegates
        Purchases.shared.delegate = self
        
        // Initial status check
        Task {
            await checkSubscriptionStatus()
            await loadAvailablePackages()
        }
    }
    
    private func setupDelegates() {
        // Listen for customer info updates
        Purchases.shared.delegate = self
    }
    
    // MARK: - Public Methods
    
    /// Check current subscription status
    func checkSubscriptionStatus() async {
        do {
            let customerInfo = try await Purchases.shared.customerInfo()
            await updateSubscriptionStatus(customerInfo: customerInfo)
        } catch {
            print("Error checking subscription status: \(error)")
        }
    }
    
    /// Load available subscription packages
    func loadAvailablePackages() async {
        isLoading = true
        
        do {
            let offerings = try await Purchases.shared.offerings()
            if let currentOffering = offerings.current {
                availablePackages = currentOffering.availablePackages
                print("✅ Loaded \(availablePackages.count) packages")
                for package in availablePackages {
                    print("📦 Package: \(package.storeProduct.productIdentifier) - \(package.storeProduct.localizedPriceString)")
                }
            } else {
                print("⚠️ No current offering available")
                availablePackages = []
            }
        } catch let error as ErrorCode {
            print("❌ RevenueCat error loading packages: \(error.localizedDescription)")
            
            // Handle specific configuration errors
            if error == .configurationError {
                print("🔧 Configuration error detected. This usually means:")
                print("   - Products need metadata in App Store Connect")
                print("   - Products aren't approved for sale")
                print("   - StoreKit configuration file is missing for testing")
                
                // For development, you might want to create mock packages
                #if DEBUG
                await createMockPackagesForTesting()
                #endif
            }
            
            availablePackages = []
        } catch {
            print("❌ Unexpected error loading packages: \(error)")
            availablePackages = []
        }
        
        isLoading = false
    }
    
    #if DEBUG
    /// Create mock packages for testing when real products aren't available
    private func createMockPackagesForTesting() async {
        print("🧪 Creating mock packages for testing...")
        
        // This is a fallback for development when products aren't configured
        // In production, this should never be called
        let mockPackages = [
            MockPackage(productID: weeklyProductID, price: "$4.99/week", title: "Weekly Premium"),
            MockPackage(productID: yearlyProductID, price: "$39.99/year", title: "Yearly Premium")
        ]
        
        // Convert mock packages to actual packages if possible
        // Note: This is a simplified approach for testing
        print("📦 Created \(mockPackages.count) mock packages for testing")
    }
    
    struct MockPackage {
        let productID: String
        let price: String
        let title: String
    }
    #endif
    
    /// Purchase a subscription package
    func purchase(package: Package) async -> RevenueCatPurchaseResult {
        isLoading = true
        
        do {
            let result = try await Purchases.shared.purchase(package: package)
            
            await updateSubscriptionStatus(customerInfo: result.customerInfo)
            
            if result.customerInfo.entitlements[entitlementID]?.isActive == true {
                // Update Supabase premium status
                try? await SupabaseAuthService.shared.updatePremiumStatus(isPremium: true)
                return .success
            } else {
                return .failed(RevenueCatServiceError.purchaseNotActive)
            }
            
        } catch let error as ErrorCode {
            if error == .purchaseCancelledError {
                return .cancelled
            } else {
                return .failed(error)
            }
        } catch {
            return .failed(error)
        }
    }
    
    /// Restore previous purchases
    func restorePurchases() async -> RevenueCatRestoreResult {
        isLoading = true
        
        do {
            let customerInfo = try await Purchases.shared.restorePurchases()
            await updateSubscriptionStatus(customerInfo: customerInfo)
            
            if customerInfo.entitlements[entitlementID]?.isActive == true {
                // Update Supabase premium status
                try? await SupabaseAuthService.shared.updatePremiumStatus(isPremium: true)
                return .success
            } else {
                return .nothingToRestore
            }
            
        } catch {
            return .failed(error)
        }
    }
    
    /// Get specific package by product ID
    func getPackage(for productID: String) -> Package? {
        return availablePackages.first { $0.storeProduct.productIdentifier == productID }
    }
    
    /// Get weekly subscription package
    var weeklyPackage: Package? {
        return getPackage(for: weeklyProductID)
    }
    
    /// Get yearly subscription package
    var yearlyPackage: Package? {
        return getPackage(for: yearlyProductID)
    }
    
    /// Check if user has specific entitlement
    func hasEntitlement(_ entitlementID: String) -> Bool {
        return customerInfo?.entitlements[entitlementID]?.isActive == true
    }
    
    /// Get subscription expiration date
    var subscriptionExpirationDate: Date? {
        return customerInfo?.entitlements[entitlementID]?.expirationDate
    }
    
    /// Check if subscription is in grace period
    var isInGracePeriod: Bool {
        return customerInfo?.entitlements[entitlementID]?.isActive == true &&
               customerInfo?.entitlements[entitlementID]?.willRenew == false
    }
    
    /// Sync user with RevenueCat when they sign in
    func syncUserWithRevenueCat() async {
        guard let user = SupabaseAuthService.shared.getCurrentUser() else { return }
        
        do {
            try await Purchases.shared.logIn(user.id.uuidString)
            await checkSubscriptionStatus()
            print("✅ User synced with RevenueCat: \(user.id.uuidString)")
        } catch {
            print("❌ Failed to sync user with RevenueCat: \(error)")
        }
    }
    
    /// Sign out user from RevenueCat
    func signOut() async {
        do {
            try await Purchases.shared.logOut()
            isSubscribed = false
            currentSubscription = nil
            customerInfo = nil
            print("✅ User signed out from RevenueCat")
        } catch {
            print("❌ Failed to sign out from RevenueCat: \(error)")
        }
    }
    
    // MARK: - Private Methods
    private func updateSubscriptionStatus(customerInfo: CustomerInfo) {
        self.customerInfo = customerInfo
        self.isSubscribed = customerInfo.entitlements[entitlementID]?.isActive == true
        
        // Update current subscription type
        if let activeSubscription = customerInfo.activeSubscriptions.first {
            self.currentSubscription = activeSubscription
        } else {
            self.currentSubscription = nil
        }
        
        isLoading = false
        
        print("💎 Premium status updated: \(isSubscribed)")
        if let expiration = subscriptionExpirationDate {
            print("📅 Subscription expires: \(expiration)")
        }
    }
}

// MARK: - PurchasesDelegate
extension RevenueCatService: PurchasesDelegate {
    nonisolated func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        Task { @MainActor in
            await updateSubscriptionStatus(customerInfo: customerInfo)
        }
    }
}

// MARK: - Helper Extensions
extension Package {
    /// Get user-friendly subscription duration
    var subscriptionDuration: String {
        if storeProduct.productIdentifier.contains("weekly") {
            return "Weekly"
        } else if storeProduct.productIdentifier.contains("yearly") {
            return "Yearly"
        } else {
            return "Subscription"
        }
    }
    
    /// Get promotional text for yearly subscription
    var promotionalText: String? {
        if storeProduct.productIdentifier.contains("yearly") {
            return "BEST VALUE - Save 70%"
        }
        return nil
    }
}

// MARK: - CustomerInfo Extensions
extension CustomerInfo {
    /// Check if user is premium subscriber
    var isPremiumSubscriber: Bool {
        return entitlements["Premium"]?.isActive == true
    }
    
    /// Get days until subscription expires
    var daysUntilExpiration: Int? {
        guard let expirationDate = entitlements["Premium"]?.expirationDate else { return nil }
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: Date(), to: expirationDate)
        return components.day
    }
}
