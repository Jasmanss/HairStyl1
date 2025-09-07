import SwiftUI

// MARK: - Scan Guide Data Models
struct ScanGuidePage: Identifiable, Equatable {
    let id = UUID()
    let imageName: String
    let fallbackImageName: String
    let title: String
    let description: String
    let accessibilityDescription: String
}

enum ScanOnboardingError: LocalizedError {
    case imageLoadingFailed(String)
    case scanInitializationFailed
    case unknown(String)
    
    var errorDescription: String? {
        switch self {
        case .imageLoadingFailed(let imageName):
            return "Failed to load image: \(imageName)"
        case .scanInitializationFailed:
            return "Unable to start camera. Please check permissions."
        case .unknown(let message):
            return message
        }
    }
}

// MARK: - Scan Onboarding State Machine
class ScanOnboardingStateMachine: ObservableObject {
    @Published var currentPageIndex = 0
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isTransitioning = false
    
    private let pages: [ScanGuidePage]
    
    init(gender: String) {
        self.pages = ScanOnboardingStateMachine.createPages(for: gender)
    }
    
    var currentPage: ScanGuidePage {
        guard currentPageIndex < pages.count else { return pages.first! }
        return pages[currentPageIndex]
    }
    
    var totalPages: Int {
        return pages.count
    }
    
    var progress: CGFloat {
        guard totalPages > 0 else { return 0 }
        return CGFloat(currentPageIndex + 1) / CGFloat(totalPages)
    }
    
    var isFirstPage: Bool {
        return currentPageIndex == 0
    }
    
    var isLastPage: Bool {
        return currentPageIndex == pages.count - 1
    }
    
    func nextPage() {
        guard currentPageIndex < pages.count - 1 else { return }
        withAnimation(.easeInOut(duration: 0.3)) {
            currentPageIndex += 1
        }
    }
    
    func previousPage() {
        guard currentPageIndex > 0 else { return }
        withAnimation(.easeInOut(duration: 0.3)) {
            currentPageIndex -= 1
        }
    }
    
    func goToPage(_ index: Int) {
        guard index >= 0 && index < pages.count else { return }
        withAnimation(.easeInOut(duration: 0.3)) {
            currentPageIndex = index
        }
    }
    
    func clearError() {
        errorMessage = nil
    }
    
    func setError(_ error: ScanOnboardingError) {
        errorMessage = error.localizedDescription
    }
    
    private static func createPages(for gender: String) -> [ScanGuidePage] {
        if gender.lowercased() == "female" {
            return [
                ScanGuidePage(
                    imageName: "topviewgirl",
                    fallbackImageName: "person.crop.circle",
                    title: "Top view (Crown)",
                    description: "Tilt your head down. Show the top so the scalp is visible.",
                    accessibilityDescription: "Example image showing proper top view angle for hair scanning"
                ),
                ScanGuidePage(
                    imageName: "backviewgirl",
                    fallbackImageName: "person.crop.circle",
                    title: "Occipital area (back view)",
                    description: "Show the back of your head. Make sure the lower hairline is visible.",
                    accessibilityDescription: "Example image showing proper back view angle for hair scanning"
                ),
                ScanGuidePage(
                    imageName: "sideviewgirl",
                    fallbackImageName: "person.crop.circle",
                    title: "Side view",
                    description: "Turn to the side. Show your hairline and temple.",
                    accessibilityDescription: "Example image showing proper side view angle for hair scanning"
                ),
                ScanGuidePage(
                    imageName: "frontviewgirl",
                    fallbackImageName: "person.crop.circle",
                    title: "Front view",
                    description: "Pull hair back. Show your full front hairline.",
                    accessibilityDescription: "Example image showing proper front view angle for hair scanning"
                )
            ]
        } else {
            return [
                ScanGuidePage(
                    imageName: "crownview",
                    fallbackImageName: "person.crop.circle",
                    title: "Top view (Crown)",
                    description: "Tilt your head down. Show the top so the scalp is visible.",
                    accessibilityDescription: "Example image showing proper top view angle for hair scanning"
                ),
                ScanGuidePage(
                    imageName: "backview",
                    fallbackImageName: "person.crop.circle",
                    title: "Occipital area (back view)",
                    description: "Show the back of your head. Make sure the lower hairline is visible.",
                    accessibilityDescription: "Example image showing proper back view angle for hair scanning"
                ),
                ScanGuidePage(
                    imageName: "sideview",
                    fallbackImageName: "person.crop.circle",
                    title: "Side view",
                    description: "Turn to the side. Show your hairline and temple.",
                    accessibilityDescription: "Example image showing proper side view angle for hair scanning"
                ),
                ScanGuidePage(
                    imageName: "frontview",
                    fallbackImageName: "person.crop.circle",
                    title: "Front view",
                    description: "Pull hair back. Show your full front hairline.",
                    accessibilityDescription: "Example image showing proper front view angle for hair scanning"
                )
            ]
        }
    }
}

// MARK: - Design System
extension CGFloat {
    static let spacing_xs: CGFloat = 4
    static let spacing_sm: CGFloat = 8
    static let spacing_md: CGFloat = 16
    static let spacing_lg: CGFloat = 24
    static let spacing_xl: CGFloat = 32
    static let spacing_xxl: CGFloat = 40
    
    static let cornerRadius_sm: CGFloat = 12
    static let cornerRadius_md: CGFloat = 16
    static let cornerRadius_lg: CGFloat = 24
    static let cornerRadius_xl: CGFloat = 28
}

// MARK: - Scan Progress Bar
struct ScanProgressBar: View {
    let progress: CGFloat
    let totalSteps: Int
    let currentStep: Int
    
    var body: some View {
        VStack(spacing: .spacing_sm) {
            GeometryReader { geo in
                let barWidth = geo.size.width
                let barHeight: CGFloat = 8
                let progressX = barWidth * progress
                
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: barHeight)
                    
                    if progress > 0 {
                        Capsule()
                            .fill(Color.black)
                            .frame(width: max(progressX, 0), height: barHeight)
                            .animation(.easeInOut(duration: 0.3), value: progress)
                    }
                }
            }
            .frame(height: 8)
            
            HStack {
                Text("Step \(currentStep) of \(totalSteps)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.gray)
                Spacer()
            }
        }
    }
}

// MARK: - Improved Scan Guide Card
struct ScanGuideCard: View {
    let page: ScanGuidePage
    @State private var imageLoadFailed = false
    @State private var isImageLoading = true
    
    var body: some View {
        GeometryReader { geometry in
            let cardWidth = geometry.size.width
            let cardHeight = min(cardWidth * 0.8, 340) // Responsive height
            
            ZStack {
                RoundedRectangle(cornerRadius: .cornerRadius_lg)
                    .fill(Color.gray.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: .cornerRadius_lg)
                            .stroke(Color.gray.opacity(0.18), lineWidth: 1)
                    )
                
                Group {
                    if imageLoadFailed {
                        // Fallback content
                        VStack(spacing: .spacing_md) {
                            Image(systemName: page.fallbackImageName)
                                .font(.system(size: 60))
                                .foregroundColor(.gray.opacity(0.6))
                            
                            Text("Preview Image")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ZStack {
                            if isImageLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .gray))
                                    .scaleEffect(1.2)
                            }
                            
                            Image(page.imageName)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: cardWidth, height: cardHeight)
                                .clipped()
                                .onAppear {
                                    isImageLoading = false
                                }
                                .onDisappear {
                                    isImageLoading = true
                                }
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: .cornerRadius_lg))
            }
            .frame(width: cardWidth, height: cardHeight)
            .onAppear {
                // Check if image exists
                if UIImage(named: page.imageName) == nil {
                    imageLoadFailed = true
                    isImageLoading = false
                }
            }
        }
        .accessibilityLabel(page.accessibilityDescription)
        .accessibilityAddTraits(.isImage)
    }
}

// MARK: - Main Scan Onboarding View
struct ScanOnboardingView: View {
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var stateMachine: ScanOnboardingStateMachine
    @State private var showFirstScan = false
    @State private var analysisCompletionObserver: NSObjectProtocol?
    
    let gender: String
    
    init(gender: String) {
        self.gender = gender
        self._stateMachine = StateObject(wrappedValue: ScanOnboardingStateMachine(gender: gender))
    }
    
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            
            VStack(spacing: 0) {
                navigationHeader
                contentArea
                actionArea
            }
        }
        .preferredColorScheme(.light)
        .onAppear {
            setupNotificationObserver()
        }
        .onDisappear {
            cleanupNotificationObserver()
        }
        .fullScreenCover(isPresented: $showFirstScan) {
            FirstScanView(gender: gender)
        }
    }
    
    // MARK: - Navigation Header
    private var navigationHeader: some View {
        HStack {
            Button(action: navigateBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.black)
                    .padding(10)
                    .background(Color.black.opacity(0.05))
                    .clipShape(Circle())
            }
            .accessibilityLabel("Go back")
            
            Spacer()
            
            // Progress indicator
            ScanProgressBar(
                progress: stateMachine.progress,
                totalSteps: stateMachine.totalPages,
                currentStep: stateMachine.currentPageIndex + 1
            )
            .frame(maxWidth: 120)
        }
        .frame(height: 44)
        .padding(.horizontal, .spacing_lg)
        .padding(.top, 10)
        .padding(.bottom, .spacing_lg)
    }
    
    // MARK: - Content Area
    private var contentArea: some View {
        VStack(spacing: .spacing_md) {
            headerSection
            tutorialPager
            pageIndicator
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: .spacing_sm) {
            Text("Scan for Your Hair Analysis")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("Capture each angle. Get instant, AI-powered hair insights.")
                .font(.system(size: 16))
                .foregroundColor(.gray)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, .spacing_lg)
        .accessibilityElement(children: .combine)
    }
    
    private var tutorialPager: some View {
        GeometryReader { geometry in
            let cardWidth = geometry.size.width - (.spacing_lg * 2)
            
            VStack(spacing: .spacing_lg) {
                // Image card
                ScanGuideCard(page: stateMachine.currentPage)
                    .frame(width: cardWidth)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                    .id(stateMachine.currentPageIndex) // Force view recreation for smooth transitions
                
                // Text content
                VStack(spacing: .spacing_sm) {
                    Text(stateMachine.currentPage.title)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                    
                    Text(stateMachine.currentPage.description)
                        .font(.system(size: 15))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
                .animation(.easeInOut(duration: 0.3), value: stateMachine.currentPageIndex)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, .spacing_lg)
        }
        .frame(height: 460)
        .gesture(
            DragGesture()
                .onEnded { value in
                    let threshold: CGFloat = 50
                    if value.translation.width > threshold && !stateMachine.isFirstPage {
                        stateMachine.previousPage()
                        triggerSelectionHaptic()
                    } else if value.translation.width < -threshold && !stateMachine.isLastPage {
                        stateMachine.nextPage()
                        triggerSelectionHaptic()
                    }
                }
        )
    }
    
    private var pageIndicator: some View {
        HStack(spacing: 10) {
            ForEach(0..<stateMachine.totalPages, id: \.self) { index in
                Button(action: {
                    stateMachine.goToPage(index)
                    triggerSelectionHaptic()
                }) {
                    Circle()
                        .fill(index == stateMachine.currentPageIndex ? Color.black : Color.gray.opacity(0.3))
                        .frame(width: 10, height: 10)
                        .scaleEffect(index == stateMachine.currentPageIndex ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.2), value: stateMachine.currentPageIndex)
                }
                .accessibilityLabel("Go to step \(index + 1)")
            }
        }
        .padding(.top, .spacing_md)
    }
    
    // MARK: - Action Area
    private var actionArea: some View {
        VStack(spacing: .spacing_md) {
            // Error message
            if let errorMessage = stateMachine.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    Text(errorMessage)
                        .font(.system(size: 14))
                        .foregroundColor(.red)
                    Spacer()
                    Button("Dismiss") {
                        stateMachine.clearError()
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.red)
                }
                .padding(.horizontal, .spacing_lg)
                .transition(.slide.combined(with: .opacity))
            }
            
            // Action buttons
            HStack(spacing: .spacing_md) {
                // Previous button (only show if not on first page)
                if !stateMachine.isFirstPage {
                    Button(action: {
                        stateMachine.previousPage()
                        triggerNavigationHaptic()
                    }) {
                        Text("Previous")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(height: 56)
                            .frame(maxWidth: .infinity)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(.cornerRadius_xl)
                    }
                    .transition(.move(edge: .leading).combined(with: .opacity))
                }
                
                // Main action button
                Button(action: handleMainAction) {
                    HStack {
                        if stateMachine.isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.8)
                            Text("Starting...")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)
                        } else {
                            Text(getMainActionText())
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                    .frame(height: 56)
                    .frame(maxWidth: .infinity)
                    .background(stateMachine.isLoading ? Color.gray : Color.black)
                    .cornerRadius(.cornerRadius_xl)
                    .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                }
                .disabled(stateMachine.isLoading || stateMachine.isTransitioning)
                .accessibilityLabel(getMainActionText())
            }
            .padding(.horizontal, .spacing_lg)
        }
        .padding(.bottom, .spacing_xl)
    }
    
    // MARK: - Navigation Functions
    private func navigateBack() {
        guard !stateMachine.isTransitioning else { return }
        triggerNavigationHaptic()
        presentationMode.wrappedValue.dismiss()
    }
    
    private func handleMainAction() {
        guard !stateMachine.isLoading && !stateMachine.isTransitioning else { return }
        
        stateMachine.clearError()
        
        if stateMachine.isLastPage {
            startScanProcess()
        } else {
            stateMachine.nextPage()
            triggerSelectionHaptic()
        }
    }
    
    private func startScanProcess() {
        stateMachine.isLoading = true
        
        // Simulate loading time and validation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            // Check camera permissions here if needed
            do {
                // Simulate potential initialization
                try validateScanRequirements()
                
                stateMachine.isLoading = false
                showFirstScan = true
                triggerSelectionHaptic()
            } catch {
                stateMachine.isLoading = false
                if let scanError = error as? ScanOnboardingError {
                    stateMachine.setError(scanError)
                } else {
                    stateMachine.setError(.unknown(error.localizedDescription))
                }
            }
        }
    }
    
    private func validateScanRequirements() throws {
        // Add any validation logic here
        // For example, camera permissions, device capabilities, etc.
        // Throw ScanOnboardingError if validation fails
    }
    
    private func getMainActionText() -> String {
        if stateMachine.isLastPage {
            return "Begin the Magic"
        } else {
            return "Next"
        }
    }
    
    // MARK: - Notification Management
    private func setupNotificationObserver() {
        analysisCompletionObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name("FirstScanAnalysisCompleted"),
            object: nil,
            queue: .main
        ) { _ in
            handleAnalysisCompletion()
        }
    }
    
    private func cleanupNotificationObserver() {
        if let observer = analysisCompletionObserver {
            NotificationCenter.default.removeObserver(observer)
            analysisCompletionObserver = nil
        }
    }
    
    private func handleAnalysisCompletion() {
        presentationMode.wrappedValue.dismiss()
    }
    
    // MARK: - Haptic Feedback
    private func triggerSelectionHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
    }
    
    private func triggerNavigationHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
}

// MARK: - Preview
struct ScanOnboardingView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            ScanOnboardingView(gender: "Female")
                .previewDisplayName("Female")
            
            ScanOnboardingView(gender: "Male")
                .previewDisplayName("Male")
        }
    }
}
