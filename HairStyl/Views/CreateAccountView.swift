import SwiftUI
import AuthenticationServices
import GoogleSignIn
import CoreHaptics

struct CreateAccountView: View {
    @State private var showingSignInSheet = false
    @State private var isSignUpPressed = false
    @State private var showingLoadingOverlay = false
    @State private var loadingMessage = ""
    @State private var navigateToScanOnboarding = false
    
    // Quiz data that needs to be saved
    let quizData: OnboardingData
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 20) {
                    Spacer()
                    
                    VStack(spacing: 12) {
                        Text("HAIRSTYL")
                            .font(Font.custom("Lot", size: 48))
                            .foregroundColor(.white)
                        
                        Text("Powered by AI")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.gray)
                    }
                    
                    Spacer()
                    
                    VStack(spacing: 24) {
                        // Success message
                        VStack(spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.green)
                            
                            Text("Onboarding Complete!")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(.white)
                            
                            Text("Great job! Your quiz answers have been saved. Now create an account to access your personalized hair analysis and recommendations.")
                                .font(.system(size: 16))
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                        }
                        
                        Spacer()
                            .frame(height: 20)
                        
                        // Create account button
                        Button(action: {
                            let impact = UIImpactFeedbackGenerator(style: .medium)
                            impact.prepare()
                            impact.impactOccurred()
                            showingSignInSheet = true
                        }) {
                            HStack {
                                Text("Create Account")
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
                            .scaleEffect(isSignUpPressed ? 0.95 : 1.0)
                            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: isSignUpPressed)
                        }
                        .padding(.horizontal, 40)
                        .buttonStyle(PlainButtonStyle())
                        .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: { pressing in
                            isSignUpPressed = pressing
                        }, perform: {})
                        
                        // Skip for now button
                        Button(action: {
                            // Navigate directly to scan onboarding without saving data
                            navigateToScanOnboarding = true
                        }) {
                            Text("Skip for now")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.gray)
                                .underline()
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.bottom, 40)
                }
                
                // Navigation Links
                NavigationLink(destination: ScanOnboardingView(gender: quizData.gender ?? "Male").navigationBarBackButtonHidden(true), isActive: $navigateToScanOnboarding) {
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
            loadingMessage = "Saving your data..."
            showingLoadingOverlay = true
        }
        
        Task {
            await saveQuizDataAndContinue()
        }
    }
    
    @MainActor
    private func saveQuizDataAndContinue() async {
        do {
            // Save the quiz data to Supabase
            try await SupabaseAuthService.shared.submitQuizAnswers(
                gender: quizData.gender,
                firstName: quizData.firstName,
                age: quizData.age,
                hasFacialHair: quizData.hasFacialHair,
                facialHairType: quizData.facialHairType,
                eyebrowType: quizData.eyebrowType,
                hairGoals: Set(quizData.hairGoals),
                washFrequency: quizData.washFrequency,
                scalpCondition: quizData.scalpCondition,
                heardFromSources: Set(quizData.heardFromSources)
            )
            
            print("✅ Quiz data saved successfully after account creation")
            
            hideLoadingOverlay()
            showingSignInSheet = false
            
            // Small delay to ensure sheet is dismissed
            try await Task.sleep(nanoseconds: 300_000_000) // 0.3 seconds
            
            // Navigate to scan onboarding
            navigateToScanOnboarding = true
            
        } catch {
            print("❌ Error saving quiz data: \(error)")
            hideLoadingOverlay()
            showingSignInSheet = false
        }
    }
}

// MARK: - Preview
struct CreateAccountView_Previews: PreviewProvider {
    static var previews: some View {
        CreateAccountView(quizData: OnboardingData(
            gender: "Male",
            firstName: "John",
            age: 25,
            hasFacialHair: true,
            facialHairType: "Beard",
            eyebrowType: "Natural",
            hairGoals: ["Grow longer", "Reduce hair loss"],
            washFrequency: "Every 2-3 days",
            scalpCondition: "Normal",
            heardFromSources: ["Social media"]
        ))
    }
} 