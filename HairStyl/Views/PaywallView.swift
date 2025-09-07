import SwiftUI
import RevenueCat

// MARK: - Paywall State Machine
enum PaywallState: Equatable {
    case loading
    case packagesLoaded
    case processing
    case success
    case error(String)
    case noPackages
    
    static func == (lhs: PaywallState, rhs: PaywallState) -> Bool {
        switch (lhs, rhs) {
        case (.loading, .loading),
             (.packagesLoaded, .packagesLoaded),
             (.processing, .processing),
             (.success, .success),
             (.noPackages, .noPackages):
            return true
        case (.error(let lhsError), .error(let rhsError)):
            return lhsError == rhsError
        default:
            return false
        }
    }
}

enum PaywallPurchaseResult {
    case success
    case cancelled
    case failed(Error)
}

class PaywallStateMachine: ObservableObject {
    @Published var currentState: PaywallState = .loading
    @Published var selectedPackage: Package?
    @Published var showAlert = false
    @Published var alertTitle = ""
    @Published var alertMessage = ""
    @Published var navigateToDashboard = false
    
    // Enhanced error handling
    private var lastError: Error?
    
    func setState(_ newState: PaywallState) {
        DispatchQueue.main.async {
            self.currentState = newState
        }
    }
    
    func selectPackage(_ package: Package) {
        selectedPackage = package
    }
    
    func showAlert(title: String, message: String, onDismiss: (() -> Void)? = nil) {
        alertTitle = title
        alertMessage = message
        showAlert = true
        
        if let onDismiss = onDismiss {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                onDismiss()
            }
        }
    }
    
    func handlePurchaseResult(_ result: PaywallPurchaseResult) {
        switch result {
        case .success:
            showAlert(title: "Welcome to Premium!", message: "Your subscription is now active. Enjoy all premium features!") {
                self.navigateToDashboard = true
            }
            
        case .cancelled:
            setState(.packagesLoaded)
            
        case .failed(let error):
            lastError = error
            showAlert(title: "Purchase Failed", message: "Unable to complete your purchase. Please try again.\n\nError: \(error.localizedDescription)")
            setState(.error(error.localizedDescription))
            
                }
    }
    
    func reset() {
        currentState = .loading
        selectedPackage = nil
        showAlert = false
        alertTitle = ""
        alertMessage = ""
        navigateToDashboard = false
        lastError = nil
    }
}

// MARK: - Enhanced Feature Item View
struct FeatureItem: View {
    let icon: String
    let iconColor: Color
    let title: String
    let description: String
    let isFirst: Bool
    let isLast: Bool
    @State private var isVisible = false
    
    init(icon: String, iconColor: Color, title: String, description: String, isFirst: Bool, isLast: Bool = false) {
        self.icon = icon
        self.iconColor = iconColor
        self.title = title
        self.description = description
        self.isFirst = isFirst
        self.isLast = isLast
    }
    
    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            // Enhanced timeline indicator with animations
            VStack(spacing: 0) {
                if !isFirst {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [iconColor.opacity(0.3), iconColor]),
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 6, height: 30)
                        .scaleEffect(y: isVisible ? 1 : 0, anchor: .top)
                        .animation(.easeOut(duration: 0.6).delay(0.1), value: isVisible)
                }
                
                ZStack {
                    Circle()
                        .fill(iconColor.opacity(0.2))
                        .frame(width: 50, height: 50)
                        .scaleEffect(isVisible ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2), value: isVisible)
                    
                    Circle()
                        .stroke(iconColor, lineWidth: 3)
                        .frame(width: 50, height: 50)
                        .scaleEffect(isVisible ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.3), value: isVisible)
                    
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(iconColor)
                        .scaleEffect(isVisible ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.4), value: isVisible)
                }
                
                if !isLast {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [iconColor, iconColor.opacity(0.3)]),
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 6, height: 30)
                        .scaleEffect(y: isVisible ? 1 : 0, anchor: .bottom)
                        .animation(.easeOut(duration: 0.6).delay(0.5), value: isVisible)
                }
            }
            
            // Enhanced content with animations
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(isVisible ? 1 : 0)
                    .offset(x: isVisible ? 0 : 20)
                    .animation(.easeOut(duration: 0.6).delay(0.3), value: isVisible)
                
                Text(description)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(nil)
                    .opacity(isVisible ? 1 : 0)
                    .offset(x: isVisible ? 0 : 20)
                    .animation(.easeOut(duration: 0.6).delay(0.4), value: isVisible)
            }
            
            Spacer()
        }
        .padding(.bottom, isLast ? 0 : 12)
        .onAppear {
            withAnimation {
                isVisible = true
            }
        }
    }
}

// MARK: - Enhanced Compact Plan Card
struct CompactPlanCard: View {
    let package: Package?
    let title: String
    let price: String
    let period: String
    let originalPrice: String?
    let discount: String?
    let isSelected: Bool
    let isMostPopular: Bool
    let onTap: () -> Void
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            triggerHapticFeedback()
            onTap()
        }) {
            ZStack {
                // Main card content
                VStack(spacing: 0) {
                    HStack {
                        // Left side - Title and pricing info
                        VStack(alignment: .leading, spacing: 4) {
                            Text(title)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(isSelected ? .black : .white)
                            
                            HStack(alignment: .center, spacing: 4) {
                                Text(price)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(isSelected ? .black : .white)
                                
                                Text(period)
                                    .font(.system(size: 12, weight: .regular))
                                    .foregroundColor(isSelected ? .black.opacity(0.7) : .white.opacity(0.7))
                            }
                            
                            if let originalPrice = originalPrice {
                                Text(originalPrice)
                                    .font(.caption2)
                                    .foregroundColor(.gray)
                                    .overlay(
                                        Rectangle()
                                            .fill(Color.gray)
                                            .frame(height: 1)
                                            .offset(y: 0)
                                    )
                            }
                        }
                        
                        Spacer()
                        
                        // Enhanced selection indicator
                        VStack {
                            if isMostPopular {
                                Spacer()
                            }
                            
                            ZStack {
                                Circle()
                                    .stroke(isSelected ? Color.black : Color.white.opacity(0.5), lineWidth: 2)
                                    .frame(width: 20, height: 20)
                                    .scaleEffect(isPressed ? 0.9 : 1.0)
                                    .animation(.easeInOut(duration: 0.1), value: isPressed)
                                
                                if isSelected {
                                    Circle()
                                        .fill(Color.black)
                                        .frame(width: 12, height: 12)
                                        .scaleEffect(isPressed ? 0.8 : 1.0)
                                        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
                                }
                            }
                            
                            if isMostPopular {
                                Spacer()
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: isMostPopular ? 80 : 70)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            isSelected ?
                            Color.white :
                            Color.white.opacity(0.05)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color.white.opacity(isSelected ? 0 : 0.3),
                                            Color.white.opacity(isSelected ? 0 : 0.1)
                                        ]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                        )
                        .shadow(
                            color: isSelected ? Color.white.opacity(0.2) : Color.clear,
                            radius: isSelected ? 8 : 0,
                            x: 0,
                            y: 0
                        )
                        .scaleEffect(isPressed ? 0.98 : 1.0)
                        .animation(.easeInOut(duration: 0.1), value: isPressed)
                )
                
                // Enhanced star badge
                if isMostPopular {
                    VStack {
                        HStack {
                            Spacer()
                            ZStack {
                                Circle()
                                    .fill(Color.blue)
                                    .frame(width: 28, height: 28)
                                    .shadow(color: Color.blue.opacity(0.4), radius: 4, x: 0, y: 2)
                                
                                Image(systemName: "star.fill")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            .offset(x: 14, y: -14)
                        }
                        Spacer()
                    }
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
        .onPressGesture(onPress: { isPressed = $0 })
    }
    
    private func triggerHapticFeedback() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
    }
}

// MARK: - Enhanced Paywall View
struct PaywallView: View {
    @StateObject private var stateMachine = PaywallStateMachine()
    @StateObject private var revenueCatService = RevenueCatService.shared
    @State private var isInitialized = false
    
    var body: some View {
        ZStack {
            // Enhanced background with subtle gradient
            LinearGradient(
                gradient: Gradient(colors: [Color.black, Color.black.opacity(0.95)]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            if stateMachine.navigateToDashboard {
                DashboardView()
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 1.05)),
                        removal: .opacity.combined(with: .scale(scale: 0.95))
                    ))
                    .zIndex(1)
            } else {
                mainPaywallContent
            }
        }
        .animation(.easeInOut(duration: 0.6), value: stateMachine.navigateToDashboard)
        .task {
            await initializePaywall()
        }
        .alert(stateMachine.alertTitle, isPresented: $stateMachine.showAlert) {
            Button("OK") {
                if stateMachine.alertMessage.contains("successfully") || stateMachine.alertMessage.contains("active") {
                    withAnimation(.easeInOut(duration: 0.6)) {
                        stateMachine.navigateToDashboard = true
                    }
                }
            }
        } message: {
            Text(stateMachine.alertMessage)
        }
        .navigationBarHidden(true)
        .navigationBarBackButtonHidden(true)
    }
    
    // MARK: - Main Paywall Content
    private var mainPaywallContent: some View {
        VStack(spacing: 0) {
            headerSection
            featuresSection
            pricingSection
            additionalInfoSection
            actionButtonSection
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 12) {
            Text("Unlock Your Best\nHairstyle Journey")
                .font(.system(size: 30, weight: .bold, design: .default))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
                .padding(.top, 25)
            
            // Enhanced navigation links
            HStack(spacing: 50) {
                NavigationLink("Privacy", destination: EmptyView())
                    .font(.system(size: 13, weight: .regular))
                    .foregroundColor(.white.opacity(0.6))
                
                Button("Restore") {
                    Task {
                        await handleRestore()
                    }
                }
                .font(.system(size: 13, weight: .regular))
                .foregroundColor(.white.opacity(0.6))
                .disabled(stateMachine.currentState == .processing)
                
                NavigationLink("Terms", destination: EmptyView())
                    .font(.system(size: 13, weight: .regular))
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.bottom, 24)
        }
    }
    
    // MARK: - Features Section
    private var featuresSection: some View {
        VStack(spacing: 0) {
            FeatureItem(
                icon: "camera.viewfinder",
                iconColor: .blue,
                title: "Smart Image Analysis",
                description: "Scan your hair, beard, and eyebrows to see what's good and what needs work.",
                isFirst: true
            )
            
            FeatureItem(
                icon: "person.crop.circle.badge.checkmark",
                iconColor: .orange,
                title: "Personal Hair Routine",
                description: "Get a personalized routine designed for your hair growth goals.",
                isFirst: false
            )
            
            FeatureItem(
                icon: "chart.line.uptrend.xyaxis",
                iconColor: .purple,
                title: "Progress History",
                description: "Track your progress with bar graphs showing your improvements.",
                isFirst: false,
                isLast: true
            )
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 32)
    }
    
    // MARK: - Pricing Section
    private var pricingSection: some View {
        Group {
            switch stateMachine.currentState {
            case .loading:
                loadingView
                
            case .noPackages:
                noPackagesView
                
            case .packagesLoaded, .error(_):
                packagesView
                
            case .processing:
                packagesView // Keep packages visible while processing
                
            case .success:
                packagesView // Keep packages visible on success
            }
        }
    }
    
    private var loadingView: some View {
        VStack {
            ProgressView("Loading subscription options...")
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .foregroundColor(.white)
            
            Text("Fetching the best deals for you...")
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
                .padding(.top, 8)
        }
        .frame(height: 160)
        .transition(.opacity.combined(with: .scale))
    }
    
    private var noPackagesView: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 40))
                .foregroundColor(.orange)
            
            Text("Subscription Options Unavailable")
                .font(.headline)
                .foregroundColor(.white)
            
            Text("We're currently setting up our subscription options. Please try again later or contact support if this issue persists.")
                .font(.body)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            
            Button("Retry") {
                Task {
                    await initializePaywall()
                }
            }
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.orange)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .disabled(stateMachine.currentState == .processing)
        }
        .frame(height: 200)
        .padding(.horizontal, 20)
        .transition(.opacity.combined(with: .scale))
    }
    
    private var packagesView: some View {
        VStack(spacing: 12) {
            ForEach(revenueCatService.availablePackages, id: \.identifier) { package in
                let isWeekly = package.storeProduct.productIdentifier.contains("weekly")
                let isYearly = package.storeProduct.productIdentifier.contains("yearly")
                
                CompactPlanCard(
                    package: package,
                    title: isWeekly ? "Weekly" : "Yearly",
                    price: package.storeProduct.localizedPriceString,
                    period: isWeekly ? "per week" : "per week",
                    originalPrice: isYearly ? "$207.48" : nil,
                    discount: nil,
                    isSelected: stateMachine.selectedPackage?.identifier == package.identifier,
                    isMostPopular: isYearly,
                    onTap: {
                        stateMachine.selectPackage(package)
                    }
                )
                .padding(.top, isWeekly ? 10 : 0)
                .disabled(stateMachine.currentState == .processing)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 30)
        .transition(.opacity.combined(with: .move(edge: .bottom)))
        .onAppear {
            // Auto-select yearly package if available and none selected
            if stateMachine.selectedPackage == nil {
                stateMachine.selectedPackage = revenueCatService.yearlyPackage ?? revenueCatService.availablePackages.first
            }
        }
    }
    
    // MARK: - Additional Info Section
    private var additionalInfoSection: some View {
        VStack(spacing: 6) {
            if let package = stateMachine.selectedPackage, package.storeProduct.productIdentifier.contains("yearly") {
                Text("That's only $0.77/week, billed annually")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
            }
            
            HStack(spacing: 4) {
                Image(systemName: "checkmark")
                    .foregroundColor(.white.opacity(0.8))
                    .font(.caption)
                Text("no commitment - cancel anytime")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(.bottom, 16)
        .opacity(stateMachine.currentState == .processing ? 0.6 : 1.0)
        .animation(.easeInOut(duration: 0.3), value: stateMachine.currentState)
    }
    
    // MARK: - Action Button Section
    private var actionButtonSection: some View {
        Button(action: {
            triggerSuccessHaptic()
            handlePurchase()
        }) {
            HStack {
                if stateMachine.currentState == .processing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .black))
                        .scaleEffect(0.8)
                    Text("Processing...")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.black)
                } else {
                    Text("Start My Journey")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.black)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .background(canPurchase ? Color.white : Color.gray.opacity(0.3))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .scaleEffect(stateMachine.currentState == .processing ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: stateMachine.currentState)
        }
        .disabled(!canPurchase)
        .padding(.horizontal, 20)
        .padding(.bottom, 30)
    }
    
    // MARK: - Computed Properties
    private var canPurchase: Bool {
        stateMachine.selectedPackage != nil &&
        stateMachine.currentState != .processing &&
        stateMachine.currentState != .loading &&
        !revenueCatService.isLoading
    }
    
    // MARK: - Functions
    private func initializePaywall() async {
        stateMachine.setState(.loading)
        await revenueCatService.loadAvailablePackages()
        
        await MainActor.run {
            if revenueCatService.availablePackages.isEmpty {
                stateMachine.setState(.noPackages)
            } else {
                stateMachine.setState(.packagesLoaded)
                // Auto-select the best package
                if stateMachine.selectedPackage == nil {
                    stateMachine.selectedPackage = revenueCatService.yearlyPackage ?? revenueCatService.availablePackages.first
                }
            }
            isInitialized = true
        }
    }
    
    private func handlePurchase() {
        guard let package = stateMachine.selectedPackage else {
            stateMachine.showAlert(title: "Error", message: "Please select a subscription plan")
            return
        }
        
        stateMachine.setState(.processing)
        print("🎯 Starting purchase for: \(package.storeProduct.productIdentifier)")
        
        Task {
            let result = await revenueCatService.purchase(package: package)
            
            await MainActor.run {
                let purchaseResult: PaywallPurchaseResult
                
                switch result {
                case .success:
                    purchaseResult = .success
                    
                    // Update premium status in Supabase
                    Task {
                        do {
                            try await SupabaseAuthService.shared.updatePremiumStatus(isPremium: true)
                            print("✅ Premium status updated in Supabase")
                        } catch {
                            print("❌ Failed to update premium status in Supabase: \(error)")
                        }
                    }
                    
                case .cancelled:
                    purchaseResult = .cancelled
                    print("🚫 Purchase cancelled by user")
                    
                case .failed(let error):
                    purchaseResult = .failed(error)
                    print("❌ Purchase failed: \(error)")
                }
                
                stateMachine.handlePurchaseResult(purchaseResult)
            }
        }
    }
    
    private func handleRestore() async {
        stateMachine.setState(.processing)
        print("🔄 Restoring purchases...")
        
        let result = await revenueCatService.restorePurchases()
        
        await MainActor.run {
            let purchaseResult: PaywallPurchaseResult
            
            switch result {
            case .success:
                purchaseResult = .success
                
                // Update premium status in Supabase
                Task {
                    do {
                        try await SupabaseAuthService.shared.updatePremiumStatus(isPremium: true)
                        print("✅ Premium status restored in Supabase")
                    } catch {
                        print("❌ Failed to update premium status in Supabase: \(error)")
                    }
                }
                
            case .nothingToRestore:
                purchaseResult = .cancelled
                print("⚠️ No purchases to restore")
                stateMachine.showAlert(title: "No Purchases Found", message: "No previous purchases were found to restore.")
                
            case .failed(let error):
                purchaseResult = .failed(error)
                print("❌ Restore failed: \(error)")
            }
            
            stateMachine.handlePurchaseResult(purchaseResult)
        }
    }
    
    // MARK: - Haptic Feedback
    private func triggerSuccessHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
}

// MARK: - Custom Button Style for Press Gesture
extension View {
    func onPressGesture(onPress: @escaping (Bool) -> Void) -> some View {
        self.scaleEffect(1.0)
            .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: onPress) {
                // Long press action
            }
    }
}

// MARK: - Preview
#Preview {
    PaywallView()
}
