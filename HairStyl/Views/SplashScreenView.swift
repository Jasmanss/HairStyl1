import SwiftUI

struct SplashScreenView: View {
    @State private var typedText = ""
    @State private var isTypingComplete = false
    @State private var showPoweredBy = false
    @State private var isAnimating = false
    @State private var showLoginView = false
    @EnvironmentObject var userDataManager: UserDataManager

    private let fullText = "HairStyl"
    private let impactFeedback = UIImpactFeedbackGenerator(style: .medium)

    var body: some View {
        ZStack {
            // Background stays black behind both views
            Color.black.ignoresSafeArea()

            // Splash screen content
            GeometryReader { geometry in
                VStack {
                    Spacer()

                    Text(typedText)
                        .font(.custom("Lot", size: dynamicFontSize(for: geometry)))
                        .foregroundColor(.white)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .padding(.horizontal, 20)
                        .multilineTextAlignment(.center)
                        .accessibilityLabel(isTypingComplete ? "HairStyl" : "Typing: \(typedText)")
                        .accessibilityHint(isAnimating ? "App name is being typed" : "HairStyl app")
                        .accessibilityAddTraits(isTypingComplete ? .isHeader : [])

                    Spacer()

                    Text("Powered by AI")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white)
                        .opacity(showPoweredBy ? 1 : 0)
                        .scaleEffect(showPoweredBy ? 1 : 0.8)
                        .padding(.bottom, geometry.safeAreaInsets.bottom + 30)
                        .accessibilityLabel("Powered by AI")
                        .accessibilityHint("Technology attribution")
                        .accessibilityHidden(!showPoweredBy)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Slide-in login view layered on top
            if showLoginView {
                LoginView()
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .identity
                    ))
                    .zIndex(1) // Ensures it's on top
            }
        }
        .animation(.easeInOut(duration: 0.35), value: showLoginView)
        .onAppear {
            resetAnimation()
            startTypingAnimation()
            initializeUserData()
        }
        .accessibilityAction(named: "Skip Animation") {
            skipToEnd()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIAccessibility.reduceMotionStatusDidChangeNotification)) { _ in
            if UIAccessibility.isReduceMotionEnabled {
                skipToEnd()
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Animation Logic

    private func resetAnimation() {
        typedText = ""
        isTypingComplete = false
        showPoweredBy = false
        isAnimating = false
        showLoginView = false
    }
    
    private func initializeUserData() {
        // Initialize user data manager early
        Task {
            await userDataManager.loadUserData()
        }
    }

    private func startTypingAnimation() {
        isAnimating = true
        impactFeedback.prepare()

        if UIAccessibility.isReduceMotionEnabled {
            skipToEnd()
            return
        }

        for (index, character) in fullText.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 0.12) {
                guard isAnimating else { return }

                typedText.append(character)
                impactFeedback.impactOccurred()

                if index == fullText.count - 1 {
                    completeAnimation()
                }
            }
        }
    }

    private func completeAnimation() {
        isTypingComplete = true
        isAnimating = false

        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            showPoweredBy = true
        }

        impactFeedback.impactOccurred(intensity: 0.7)

        // Slight delay before showing login
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation {
                showLoginView = true
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            UIAccessibility.post(notification: .announcement, argument: "HairStyl app loaded")
        }
    }

    private func skipToEnd() {
        isAnimating = false
        typedText = fullText
        isTypingComplete = true
        showPoweredBy = true
        showLoginView = true
    }

    // MARK: - Dynamic Font Sizes

    private func dynamicFontSize(for geometry: GeometryProxy) -> CGFloat {
        let minDimension = min(geometry.size.width, geometry.size.height)
        return max(30, min(minDimension * 0.12, 80))
    }

    private func dynamicSubtitleSize(for geometry: GeometryProxy) -> CGFloat {
        let baseFontSize = geometry.size.width * 0.04
        return max(12, min(baseFontSize, 20))
    }
}

#Preview {
    SplashScreenView()
        .environmentObject(UserDataManager.shared)
}
