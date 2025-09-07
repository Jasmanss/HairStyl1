import SwiftUI
import AuthenticationServices
import GoogleSignIn
import CoreHaptics
import Foundation

struct LoginView: View {
    @StateObject private var userDataManager = UserDataManager.shared
    @State private var showingSignInSheet = false
    @State private var isSignUpPressed = false
    @State private var isGetStartedPressed = false
    @State private var navigateToQuiz = false
    @State private var showingLoadingOverlay = false
    @State private var loadingMessage = ""
    @State private var navigateToDashboard = false
    @State private var navigateToExistingQuiz = false
    @State private var navigateToPaywall = false
    @State private var navigateToScanOnboarding = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 20) {
                    Spacer()

                    VStack(spacing: 12) {
                        Text("HAIRSTYL")
                            .font(Font.custom("Lot", size: 48)) // Replace with your LOT PostScript name
                            .foregroundColor(.white)

                        Text("Powered by AI")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.gray)
                    }

                    Spacer()

                    VStack(spacing: 16) {
                        Button(action: {
                            let impact = UIImpactFeedbackGenerator(style: .medium)
                            impact.prepare()
                            impact.impactOccurred()
                            navigateToQuiz = true
                        }) {
                            HStack {
                                Text("Get Started")
                                    .font(.system(size: 18, weight: .semibold))
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 18, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(
                                LinearGradient(
                                    colors: [Color.purple.opacity(0.8), Color.pink.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(30)
                            .shadow(color: Color.purple.opacity(0.4), radius: 10, x: 0, y: 5)
                            .scaleEffect(isGetStartedPressed ? 0.95 : 1.0)
                            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: isGetStartedPressed)
                        }
                        .padding(.horizontal, 40)
                        .buttonStyle(PlainButtonStyle())
                        .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: { pressing in
                            isGetStartedPressed = pressing
                        }, perform: {})

                        Button(action: {
                            let impact = UIImpactFeedbackGenerator(style: .light)
                            impact.prepare()
                            impact.impactOccurred()
                            showingSignInSheet = true
                        }) {
                            HStack(spacing: 4) {
                                Text("Already have an account?")
                                    .foregroundColor(.gray)
                                Text("Sign In")
                                    .foregroundColor(.white)
                                    .fontWeight(.semibold)
                            }
                            .font(.system(size: 14))
                            .scaleEffect(isSignUpPressed ? 0.95 : 1.0)
                            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: isSignUpPressed)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: { pressing in
                            isSignUpPressed = pressing
                        }, perform: {})
                    }
                    .padding(.bottom, 40)
                }

                // Navigation Links
                NavigationLink(destination: QuizView().navigationBarBackButtonHidden(true), isActive: $navigateToQuiz) {
                    EmptyView()
                }
                
                NavigationLink(destination: DashboardView().navigationBarBackButtonHidden(true), isActive: $navigateToDashboard) {
                    EmptyView()
                }
                
                NavigationLink(destination: QuizView().navigationBarBackButtonHidden(true), isActive: $navigateToExistingQuiz) {
                    EmptyView()
                }

                NavigationLink(destination: PaywallView().navigationBarBackButtonHidden(true), isActive: $navigateToPaywall) {
                    EmptyView()
                }
                
                NavigationLink(destination: ScanOnboardingView(gender: userDataManager.userData?.gender ?? "Male").navigationBarBackButtonHidden(true), isActive: $navigateToScanOnboarding) {
                    EmptyView()
                }

                // Loading Overlay
                if showingLoadingOverlay {
                    LoadingOverlay(message: loadingMessage)
                        .transition(.opacity)
                        .zIndex(1000)
                }
            }
        }
        .sheet(isPresented: $showingSignInSheet) {
            SignInSheet(
                onSignInStart: { provider in
                    showLoadingOverlay(for: provider)
                },
                onPopupShown: {
                    // Hide loading when popup appears
                    hideLoadingOverlay()
                },
                onSignInComplete: { success in
                    if success {
                        handleSuccessfulSignIn()
                    } else {
                        hideLoadingOverlay()
                    }
                }
            )
            .presentationDetents([.fraction(0.5)])
            .presentationDragIndicator(.hidden)
            .presentationCornerRadius(30)
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Helper Functions
    
    private func showLoadingOverlay(for provider: String) {
        withAnimation(.easeInOut(duration: 0.3)) {
            loadingMessage = "Opening \(provider) Sign In..."
            showingLoadingOverlay = true
        }
    }
    
    private func hideLoadingOverlay() {
        withAnimation(.easeInOut(duration: 0.3)) {
            showingLoadingOverlay = false
        }
    }
    
    private func handleSuccessfulSignIn() {
        withAnimation(.easeInOut(duration: 0.3)) {
            loadingMessage = "Checking your profile..."
            showingLoadingOverlay = true
        }
        
        Task {
            await checkUserStatusAndRedirect()
        }
    }
    
    @MainActor
    private func checkUserStatusAndRedirect() async {
        do {
            let userStatus = try await SupabaseAuthService.shared.checkUserStatus()
            
            // Start background preloading of scan history images immediately
            Task {
                await preloadScanHistoryImages()
            }
            
            hideLoadingOverlay()
            
            // Dismiss the sign-in sheet first
            showingSignInSheet = false
            
            // Small delay to ensure sheet is dismissed
            try await Task.sleep(nanoseconds: 300_000_000) // 0.3 seconds
            
            // Navigate based on user status
            switch userStatus {
            case .existingUserWithCompletedOnboardingAndPremium:
                print("🏠 Redirecting to Dashboard - Premium user with completed onboarding")
                navigateToDashboard = true
                
            case .existingUserWithCompletedOnboardingNoScans:
                print("📸 Redirecting to ScanOnboarding - User completed onboarding but needs scans")
                navigateToScanOnboarding = true
                
            case .existingUserWithCompletedOnboardingAndScansNotPremium:
                print("💰 Redirecting to Paywall - User completed onboarding and scans but not premium")
                navigateToPaywall = true
                
            case .existingUserWithIncompleteOnboarding:
                print("📋 Redirecting to Quiz - User exists but onboarding incomplete")
                navigateToExistingQuiz = true
                
            case .newUser:
                print("👋 Redirecting to Quiz - New user")
                navigateToQuiz = true
            }
            
        } catch {
            print("❌ Error checking user status: \(error)")
            hideLoadingOverlay()
            showingSignInSheet = false
        }
    }
    
    // MARK: - Background Image Preloading
    private func preloadScanHistoryImages() async {
        print("🖼️ Starting background preload of scan history images...")
        
        // Fetch scan history in background
        await ScanHistoryService.shared.fetchScanHistory()
        
        // Get all image URLs from analysis sessions
        let imageUrls = ScanHistoryService.shared.analysisSessions.flatMap { session in
            session.scans.map { $0.imageURL }
        }
        
        print("🖼️ Preloading \(imageUrls.count) scan history images in background...")
        
        // Start preloading images in background with low priority
        Task(priority: .background) {
            ImageCacheManager.shared.preloadImages(from: imageUrls)
            print("✅ Background image preloading completed")
        }
    }
}

// MARK: - Enhanced SignInSheet

struct SignInSheet: View {
    @Environment(\.dismiss) var dismiss
    let onSignInStart: (String) -> Void
    let onPopupShown: () -> Void
    let onSignInComplete: (Bool) -> Void

    var body: some View {
        VStack(spacing: 24) {
            // Top bar
            ZStack {
                Text("Sign In")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.black)
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(.black)
                    }
                }
            }
            .padding(.top, 20)
            .padding(.horizontal, 20)

            Spacer()

            VStack(spacing: 16) {
                // Apple Sign-In
                SignInWithAppleButton(.signIn) { request in
                    onSignInStart("Apple")
                    SupabaseAuthService.shared.prepareAppleRequest(request)
                    
                    // Hide loading when Apple popup appears
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        onPopupShown()
                    }
                } onCompletion: { result in
                    handleAppleSignInResult(result)
                }
                .signInWithAppleButtonStyle(.white)
                .frame(height: 55)
                .frame(maxWidth: 375)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )

                // Google Sign-In
                Button(action: {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.prepare()
                    impact.impactOccurred()
                    
                    onSignInStart("Google")
                    
                    // Hide loading when Google popup appears
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        onPopupShown()
                    }
                    
                    handleGoogleSignIn()
                }) {
                    HStack(spacing: 5) {
                        Image("google_logo")
                            .resizable()
                            .frame(width: 30, height: 30)

                        Text("Sign in with Google")
                            .font(.system(size: 21, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .frame(height: 60)
                    .frame(maxWidth: 375)
                    .background(Color.black)
                    .cornerRadius(12)
                    .padding(.horizontal, 24)
                }
                .buttonStyle(PlainButtonStyle())
            }

            Spacer()

            VStack(spacing: 4) {
                Text("By continuing you agree to HairStyl's")
                    .font(.system(size: 12))
                    .foregroundColor(.black)

                HStack(spacing: 4) {
                    Button(action: {
                        if let url = URL(string: "https://vengeanceintelligence.com") {
                            UIApplication.shared.open(url)
                        }
                    }) {
                        Text("Terms and Conditions")
                            .font(.system(size: 12, weight: .medium))
                            .underline()
                            .foregroundColor(.black)
                    }

                    Text("and")
                        .font(.system(size: 12))
                        .foregroundColor(.black)

                    Button(action: {
                        if let url = URL(string: "https://vengeanceintelligence.com") {
                            UIApplication.shared.open(url)
                        }
                    }) {
                        Text("Privacy Policy")
                            .font(.system(size: 12, weight: .medium))
                            .underline()
                            .foregroundColor(.black)
                    }
                }
            }
            .padding(.bottom, 16)
        }
        .background(Color.white.ignoresSafeArea())
    }
    
    // MARK: - Sign In Handlers
    
    private func handleAppleSignInResult(_ result: Swift.Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authResults):
            if let credential = authResults.credential as? ASAuthorizationAppleIDCredential,
               let tokenData = credential.identityToken,
               let token = String(data: tokenData, encoding: .utf8) {
                
                print("🍎 Apple Token: \(token.prefix(20))...")
                
                Task {
                    do {
                        try await SupabaseAuthService.shared.signInWithApple(idToken: token)
                        await MainActor.run {
                            onSignInComplete(true)
                        }
                    } catch {
                        print("❌ Apple sign-in failed: \(error)")
                        await MainActor.run {
                            onSignInComplete(false)
                        }
                    }
                }
            } else {
                print("❌ Apple sign-in failed: Invalid credentials")
                onSignInComplete(false)
            }
        case .failure(let error):
            print("❌ Apple sign-in failed: \(error)")
            onSignInComplete(false)
        }
    }
    
    private func handleGoogleSignIn() {
        guard let rootVC = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
            .first else {
            onSignInComplete(false)
            return
        }

        GIDSignIn.sharedInstance.signIn(withPresenting: rootVC) { result, error in
            if let error = error {
                print("❌ Google sign-in failed: \(error)")
                onSignInComplete(false)
                return
            }
            
            guard let user = result?.user else {
                print("❌ Google sign-in failed: No user")
                onSignInComplete(false)
                return
            }
            
            let idToken = user.idToken?.tokenString ?? ""
            let accessToken = user.accessToken.tokenString

            Task {
                do {
                    try await SupabaseAuthService.shared.signInWithGoogle(idToken: idToken, accessToken: accessToken)
                    await MainActor.run {
                        onSignInComplete(true)
                    }
                } catch {
                    print("❌ Google sign-in failed: \(error)")
                    await MainActor.run {
                        onSignInComplete(false)
                    }
                }
            }
        }
    }
}

// Preview
struct LoginView_Previews: PreviewProvider {
    static var previews: some View {
        LoginView()
    }
}
