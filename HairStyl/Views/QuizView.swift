import SwiftUI
import StoreKit
import UserNotifications

extension Set {
    mutating func toggle(_ element: Element, maxCount: Int = 3) {
        if contains(element) {
            remove(element)
        } else if count < maxCount {
            insert(element)
        }
    }
}

// MARK: - Quiz State Machine
enum QuizQuestion: Int, CaseIterable {
    case gender = 1
    case nameAge = 2
    case facialHair = 3
    case facialHairType = 4
    case eyebrows = 5
    case hairGoals = 6
    case washFrequency = 7
    case scalpCondition = 8
    case heardFrom = 9
    case rating = 10
    case notifications = 11
    
    var title: String {
        switch self {
        case .gender: return "Choose your Gender"
        case .nameAge: return "Name & Age"
        case .facialHair: return "Do you have facial hair?"
        case .facialHairType: return "What type of facial hair do you have?"
        case .eyebrows: return "What type of eyebrows do you have?"
        case .hairGoals: return "Hair Goal"
        case .washFrequency: return "How often do you wash your hair"
        case .scalpCondition: return "Scalp Condition"
        case .heardFrom: return "Where did you hear about us?"
        case .rating: return "Leave a rating"
        case .notifications: return "Stay on Track"
        }
    }
    
    var description: String? {
        switch self {
        case .gender, .facialHair, .facialHairType, .eyebrows, .hairGoals, .washFrequency, .scalpCondition:
            return "This helps customize your plan"
        case .heardFrom:
            return nil
        case .nameAge:
            return "Tell us a bit about yourself"
        case .rating, .notifications:
            return nil
        }
    }
}

class QuizStateMachine: ObservableObject {
    @Published var currentQuestion: QuizQuestion = .gender
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private var gender: String?
    
    func getQuestionFlow(for gender: String?) -> [QuizQuestion] {
        guard let gender = gender else {
            return [.gender]
        }
        
        if gender == "Female" {
            return [.gender, .nameAge, .eyebrows, .hairGoals, .washFrequency, .scalpCondition, .heardFrom, .rating, .notifications]
        } else {
            return [.gender, .nameAge, .facialHair, .facialHairType, .eyebrows, .hairGoals, .washFrequency, .scalpCondition, .heardFrom, .rating, .notifications]
        }
    }
    
    func canNavigateForward(from question: QuizQuestion, with data: QuizData) -> Bool {
        switch question {
        case .gender:
            return data.gender != nil
        case .nameAge:
            return !data.firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && data.age != nil
        case .facialHair:
            return data.hasFacialHair != nil
        case .facialHairType:
            return data.hasFacialHair == true ? data.facialHairType != nil : true
        case .eyebrows:
            return data.eyebrowType != nil
        case .hairGoals:
            return !data.hairGoals.isEmpty
        case .washFrequency:
            return data.washFrequency != nil
        case .scalpCondition:
            return data.scalpCondition != nil
        case .heardFrom:
            return !data.heardFromSources.isEmpty
        case .rating, .notifications:
            return true
        }
    }
    
    func getNextQuestion(from current: QuizQuestion, with data: QuizData) -> QuizQuestion? {
        let flow = getQuestionFlow(for: data.gender)
        guard let currentIndex = flow.firstIndex(of: current) else { return nil }
        
        var nextIndex = currentIndex + 1
        
        // Skip facial hair type if user doesn't have facial hair
        if current == .facialHair && data.hasFacialHair == false && data.gender == "Male" {
            nextIndex += 1 // Skip facialHairType
        }
        
        guard nextIndex < flow.count else { return nil }
        return flow[nextIndex]
    }
    
    func getPreviousQuestion(from current: QuizQuestion, with data: QuizData) -> QuizQuestion? {
        let flow = getQuestionFlow(for: data.gender)
        guard let currentIndex = flow.firstIndex(of: current), currentIndex > 0 else { return nil }
        
        var previousIndex = currentIndex - 1
        
        // Skip facial hair type when going back if user doesn't have facial hair
        if current == .eyebrows && data.hasFacialHair == false && data.gender == "Male" {
            previousIndex -= 1 // Skip back over facialHairType
        }
        
        return flow[previousIndex]
    }
    
    func getProgress(for question: QuizQuestion, with data: QuizData) -> CGFloat {
        let flow = getQuestionFlow(for: data.gender)
        guard let currentIndex = flow.firstIndex(of: question) else { return 0 }
        return CGFloat(currentIndex + 1) / CGFloat(flow.count)
    }
    
    func isLastQuestion(_ question: QuizQuestion, for data: QuizData) -> Bool {
        let flow = getQuestionFlow(for: data.gender)
        return question == flow.last
    }
}

// MARK: - Quiz Data Model
struct QuizData {
    var gender: String?
    var firstName: String = ""
    var age: Int?
    var hairGoals: Set<String> = []
    var washFrequency: String?
    var scalpCondition: String?
    var hasFacialHair: Bool?
    var facialHairType: String?
    var eyebrowType: String?
    var heardFromSources: Set<String> = []
    
    mutating func resetFacialHairType() {
        if hasFacialHair == false {
            facialHairType = nil
        }
    }
}

struct QuizProgressBar: View {
    var progress: CGFloat
    var barColor: Color = .black
    var backgroundColor: Color = Color.gray.opacity(0.2)
    
    var body: some View {
        GeometryReader { geo in
            let barWidth = geo.size.width
            let barHeight: CGFloat = 8
            let progressX = barWidth * progress
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(backgroundColor)
                    .frame(height: barHeight)
                if progress > 0 {
                    Capsule()
                        .fill(barColor)
                        .frame(width: max(progressX, 0), height: barHeight)
                        .animation(.easeInOut(duration: 0.3), value: progress)
                }
            }
        }
        .frame(height: 30)
        .padding(.horizontal, 10)
    }
}

struct QuizView: View {
    @StateObject private var stateMachine = QuizStateMachine()
    @State private var quizData = QuizData()
    @State private var showingAgePicker = false
    @State private var selectedAge: Int = 25
    @State private var showLoginView = false
    @State private var showScanOnboarding = false
    @State private var showCreateAccountView = false
    @State private var notificationPermissionGranted = false
    @State private var notificationButtonPressed = false
    @State private var keyboardHeight: CGFloat = 0
    @State private var isNavigating = false
    @State private var isAnimating = false
    
    @FocusState private var firstNameFieldIsFocused: Bool
    
    let minAge = 12
    let maxAge = 80
    let heardFromOptions = ["Tiktok", "Instagram", "Youtube", "Facebook", "Friends/Family", "Other"]
    
    var body: some View {
        ZStack {
            Color.white.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 0) {
                // Navigation and progress area
                HStack {
                    Button(action: navigateBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.black)
                            .padding(10)
                            .background(Color.black.opacity(0.05))
                            .clipShape(Circle())
                    }
                    
                    QuizProgressBar(progress: stateMachine.getProgress(for: stateMachine.currentQuestion, with: quizData))
                        .frame(height: 8)
                        .padding(.horizontal, 10)
                    
                    Spacer()
                }
                .frame(height: 44)
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 20)
                
                // Question content
                ScrollView {
                    VStack(alignment: .leading, spacing: 30) {
                        currentQuestionView
                    }
                    .padding(.horizontal, 20)
                }
                .scrollDismissesKeyboard(.immediately)
            }
            
            // Floating continue button
            VStack {
                Spacer()
                Spacer(minLength: 45)
                
                if stateMachine.isLoading {
                    Button(action: {}) {
                        HStack {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.8)
                            Text("Saving...")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Color.gray)
                        .cornerRadius(28)
                        .padding(.horizontal, 24)
                    }
                    .disabled(true)
                } else {
                    Button(action: navigateForward) {
                        Text(getButtonText())
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(canContinue() ? Color.black : Color.gray.opacity(0.3))
                            .cornerRadius(28)
                            .padding(.horizontal, 24)
                            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                    }
                    .disabled(!canContinue() || isNavigating)
                }
                
                // Error message
                if let errorMessage = stateMachine.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 14))
                        .foregroundColor(.red)
                        .padding(.horizontal, 24)
                        .padding(.top, 8)
                }
            }
            .padding(.bottom, keyboardHeight > 0 ? 16 : 20)
        }
        .preferredColorScheme(.light)
        .onAppear {
            checkNotificationPermission()
        }
        .onDisappear {
            firstNameFieldIsFocused = false
        }
        .onTapGesture {
            firstNameFieldIsFocused = false
        }
        .onChange(of: firstNameFieldIsFocused) { isFocused in
            if !isFocused {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { notification in
            if let keyboardFrame: NSValue = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue {
                let keyboardRectangle = keyboardFrame.cgRectValue
                keyboardHeight = keyboardRectangle.height
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardHeight = 0
        }
        .fullScreenCover(isPresented: $showLoginView) {
            LoginView()
                .transition(.move(edge: .leading))
        }
        .fullScreenCover(isPresented: $showScanOnboarding) {
            ScanOnboardingView(gender: quizData.gender ?? "Male")
        }
        .fullScreenCover(isPresented: $showCreateAccountView) {
            CreateAccountView(quizData: OnboardingData(
                gender: quizData.gender,
                firstName: quizData.firstName,
                age: quizData.age,
                hasFacialHair: quizData.hasFacialHair,
                facialHairType: quizData.facialHairType,
                eyebrowType: quizData.eyebrowType,
                hairGoals: Array(quizData.hairGoals),
                washFrequency: quizData.washFrequency,
                scalpCondition: quizData.scalpCondition,
                heardFromSources: Array(quizData.heardFromSources)
            ))
            .transition(.move(edge: .leading))
        }
    }
    
    // MARK: - Current Question View
    @ViewBuilder
    var currentQuestionView: some View {
        switch stateMachine.currentQuestion {
        case .gender:
            genderQuestionView
        case .nameAge:
            nameAgeQuestionView
        case .facialHair:
            facialHairQuestionView
        case .facialHairType:
            facialHairTypeQuestionView
        case .eyebrows:
            eyebrowQuestionView
        case .hairGoals:
            hairGoalQuestionView
        case .washFrequency:
            washFrequencyQuestionView
        case .scalpCondition:
            scalpConditionQuestionView
        case .heardFrom:
            heardFromQuestionView
        case .rating:
            ratingPageView()
        case .notifications:
            notificationPageView()
        }
    }
    
    // MARK: - Navigation Functions
    private func navigateForward() {
        guard !isNavigating else { return }
        isNavigating = true
        stateMachine.errorMessage = nil
        
        // Clear error message
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.isNavigating = false
        }
        
        if stateMachine.isLastQuestion(stateMachine.currentQuestion, for: quizData) {
            handleQuizCompletion()
        } else if let nextQuestion = stateMachine.getNextQuestion(from: stateMachine.currentQuestion, with: quizData) {
            withAnimation(.easeInOut(duration: 0.3)) {
                stateMachine.currentQuestion = nextQuestion
            }
            triggerNavigationHaptic()
        }
    }
    
    private func navigateBack() {
        guard !isNavigating else { return }
        
        if stateMachine.currentQuestion == .gender {
            withAnimation(.easeInOut) {
                showLoginView = true
            }
            return
        }
        
        if let previousQuestion = stateMachine.getPreviousQuestion(from: stateMachine.currentQuestion, with: quizData) {
            withAnimation(.easeInOut(duration: 0.3)) {
                stateMachine.currentQuestion = previousQuestion
            }
            triggerNavigationHaptic()
        }
    }
    
    private func handleQuizCompletion() {
        let isAuthenticated = SupabaseAuthService.shared.getCurrentUser() != nil
        
        if isAuthenticated {
            submitQuizData()
        } else {
            showCreateAccountView = true
        }
    }
    
    private func submitQuizData() {
        stateMachine.isLoading = true
        
        Task {
            do {
                try await SupabaseAuthService.shared.submitQuizAnswers(
                    gender: quizData.gender,
                    firstName: quizData.firstName,
                    age: quizData.age,
                    hasFacialHair: quizData.hasFacialHair,
                    facialHairType: quizData.facialHairType,
                    eyebrowType: quizData.eyebrowType,
                    hairGoals: quizData.hairGoals,
                    washFrequency: quizData.washFrequency,
                    scalpCondition: quizData.scalpCondition,
                    heardFromSources: quizData.heardFromSources
                )
                
                await MainActor.run {
                    stateMachine.isLoading = false
                    showScanOnboarding = true
                    print("✅ Quiz answers saved successfully.")
                }
            } catch {
                await MainActor.run {
                    stateMachine.isLoading = false
                    stateMachine.errorMessage = "Failed to save your answers. Please try again."
                    print("❌ Failed to save quiz answers: \(error)")
                }
            }
        }
    }
    
    private func canContinue() -> Bool {
        return stateMachine.canNavigateForward(from: stateMachine.currentQuestion, with: quizData)
    }
    
    private func getButtonText() -> String {
        if stateMachine.isLastQuestion(stateMachine.currentQuestion, for: quizData) {
            return "Scan Now"
        }
        return "Continue"
    }
    
    // MARK: - Question Views
    @ViewBuilder
    var genderQuestionView: some View {
        questionView(title: stateMachine.currentQuestion.title, description: stateMachine.currentQuestion.description) {
            VStack(spacing: 20) {
                Spacer()
                Spacer()
                optionButton(option: "👔 Male", isSelected: quizData.gender == "Male") {
                    quizData.gender = "Male"
                    triggerSelectionHaptic()
                }
                optionButton(option: "👗 Female", isSelected: quizData.gender == "Female") {
                    quizData.gender = "Female"
                    triggerSelectionHaptic()
                }
                Spacer()
                Spacer()
            }
        }
    }
    
    @ViewBuilder
    var nameAgeQuestionView: some View {
        questionView(title: stateMachine.currentQuestion.title, description: stateMachine.currentQuestion.description) {
            VStack(spacing: 25) {
                // First Name Field
                VStack(alignment: .leading, spacing: 8) {
                    Text("First Name")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.black)
                    
                    ZStack(alignment: .leading) {
                        if quizData.firstName.isEmpty {
                            Text("Enter your first name")
                                .foregroundColor(Color.gray.opacity(0.4))
                                .font(.system(size: 18))
                                .padding(.horizontal, 20)
                        }
                        TextField("", text: $quizData.firstName)
                            .font(.system(size: 18))
                            .foregroundColor(.black)
                            .accentColor(.black)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 22)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                            .autocapitalization(.words)
                            .disableAutocorrection(true)
                            .focused($firstNameFieldIsFocused)
                            .submitLabel(.done)
                            .onSubmit {
                                firstNameFieldIsFocused = false
                            }
                    }
                }
                
                // Age Field
                VStack(alignment: .leading, spacing: 8) {
                    Text("Age")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.black)
                    
                    Button(action: {
                        firstNameFieldIsFocused = false
                        selectedAge = quizData.age ?? minAge
                        showingAgePicker = true
                        triggerSelectionHaptic()
                    }) {
                        HStack {
                            if showingAgePicker {
                                Text("\(selectedAge)")
                                    .font(.system(size: 18))
                                    .foregroundColor(.black)
                            } else if let age = quizData.age {
                                Text("\(age)")
                                    .font(.system(size: 18))
                                    .foregroundColor(.black)
                            } else {
                                Text("Select your age")
                                    .font(.system(size: 18))
                                    .foregroundColor(Color.gray.opacity(0.4))
                            }
                            Spacer()
                            Image(systemName: "chevron.down")
                                .foregroundColor(.gray)
                                .font(.system(size: 14))
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 22)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                    .sheet(isPresented: $showingAgePicker) {
                        NavigationView {
                            VStack {
                                Picker("Age", selection: $selectedAge) {
                                    ForEach(minAge...maxAge, id: \.self) { ageValue in
                                        Text("\(ageValue)").tag(ageValue)
                                    }
                                }
                                .pickerStyle(.wheel)
                                .onChange(of: selectedAge) { newValue in
                                    // Validate age range
                                    if newValue < minAge {
                                        selectedAge = minAge
                                    } else if newValue > maxAge {
                                        selectedAge = maxAge
                                    }
                                }
                            }
                            .navigationTitle("Select Age")
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .navigationBarLeading) {
                                    Button("Cancel") {
                                        selectedAge = quizData.age ?? minAge
                                        showingAgePicker = false
                                    }
                                }
                                ToolbarItem(placement: .navigationBarTrailing) {
                                    Button("Done") {
                                        quizData.age = selectedAge
                                        showingAgePicker = false
                                        triggerSelectionHaptic()
                                    }
                                }
                            }
                        }
                        .presentationDetents([.height(300)])
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    var facialHairQuestionView: some View {
        questionView(title: stateMachine.currentQuestion.title, description: stateMachine.currentQuestion.description) {
            VStack(spacing: 20) {
                Spacer()
                Spacer()
                optionButton(option: "🧔‍♂️ Yes", isSelected: quizData.hasFacialHair == true) {
                    quizData.hasFacialHair = true
                    triggerSelectionHaptic()
                }
                optionButton(option: "🙂 No", isSelected: quizData.hasFacialHair == false) {
                    quizData.hasFacialHair = false
                    quizData.resetFacialHairType()
                    triggerSelectionHaptic()
                }
                Spacer()
                Spacer()
            }
        }
    }
    
    @ViewBuilder
    var facialHairTypeQuestionView: some View {
        questionView(title: stateMachine.currentQuestion.title, description: stateMachine.currentQuestion.description) {
            VStack(spacing: 15) {
                Spacer()
                Spacer()
                optionButton(option: "🧔 Full", isSelected: quizData.facialHairType == "Full") {
                    quizData.facialHairType = "Full"
                    triggerSelectionHaptic()
                }
                optionButton(option: "🥸 Patchy", isSelected: quizData.facialHairType == "Patchy") {
                    quizData.facialHairType = "Patchy"
                    triggerSelectionHaptic()
                }
                optionButton(option: "😏 Stubble", isSelected: quizData.facialHairType == "Stubble") {
                    quizData.facialHairType = "Stubble"
                    triggerSelectionHaptic()
                }
                Spacer()
                Spacer()
            }
        }
    }
    
    @ViewBuilder
    var eyebrowQuestionView: some View {
        questionView(title: stateMachine.currentQuestion.title, description: stateMachine.currentQuestion.description) {
            VStack(spacing: 15) {
                Spacer()
                Spacer()
                optionButton(option: "🤨 Thick", isSelected: quizData.eyebrowType == "Thick") {
                    quizData.eyebrowType = "Thick"
                    triggerSelectionHaptic()
                }
                optionButton(option: "😊 Thin", isSelected: quizData.eyebrowType == "Thin") {
                    quizData.eyebrowType = "Thin"
                    triggerSelectionHaptic()
                }
                optionButton(option: "😐 Sparse", isSelected: quizData.eyebrowType == "Sparse") {
                    quizData.eyebrowType = "Sparse"
                    triggerSelectionHaptic()
                }
                Spacer()
                Spacer()
            }
        }
    }
    
    @ViewBuilder
    var hairGoalQuestionView: some View {
        questionView(title: stateMachine.currentQuestion.title, description: stateMachine.currentQuestion.description) {
            VStack(spacing: 15) {
                HStack {
                    Text("Select up to 3 goals")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.gray)
                    Spacer()
                    Text("\(quizData.hairGoals.count)/3")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(quizData.hairGoals.count >= 3 ? .orange : .gray)
                }
                .padding(.bottom, 10)
                
                optionButton(option: "🌱 Hair Regrowth", isSelected: quizData.hairGoals.contains("Hair Regrowth"), isDisabled: !quizData.hairGoals.contains("Hair Regrowth") && quizData.hairGoals.count >= 3) {
                    quizData.hairGoals.toggle("Hair Regrowth")
                }
                optionButton(option: "✨ Healthy Hair", isSelected: quizData.hairGoals.contains("Healthy Hair"), isDisabled: !quizData.hairGoals.contains("Healthy Hair") && quizData.hairGoals.count >= 3) {
                    quizData.hairGoals.toggle("Healthy Hair")
                }
                optionButton(option: "💇‍♂️ Styling & Maintaining", isSelected: quizData.hairGoals.contains("Styling & Maintaining"), isDisabled: !quizData.hairGoals.contains("Styling & Maintaining") && quizData.hairGoals.count >= 3) {
                    quizData.hairGoals.toggle("Styling & Maintaining")
                }
                optionButton(option: "📉 Recession", isSelected: quizData.hairGoals.contains("Recession"), isDisabled: !quizData.hairGoals.contains("Recession") && quizData.hairGoals.count >= 3) {
                    quizData.hairGoals.toggle("Recession")
                }
                
                if quizData.gender == "Male" {
                    optionButton(option: "🧔‍♂️ Beard Growth", isSelected: quizData.hairGoals.contains("Beard Growth"), isDisabled: !quizData.hairGoals.contains("Beard Growth") && quizData.hairGoals.count >= 3) {
                        quizData.hairGoals.toggle("Beard Growth")
                    }
                }
                
                optionButton(option: "🤨 Eyebrow Fullness", isSelected: quizData.hairGoals.contains("Eyebrow Fullness"), isDisabled: !quizData.hairGoals.contains("Eyebrow Fullness") && quizData.hairGoals.count >= 3) {
                    quizData.hairGoals.toggle("Eyebrow Fullness")
                }
            }
        }
    }
    
    @ViewBuilder
    var washFrequencyQuestionView: some View {
        questionView(title: stateMachine.currentQuestion.title, description: stateMachine.currentQuestion.description) {
            VStack(spacing: 15) {
                Spacer()
                Spacer()
                optionButton(option: "🚿 Daily", isSelected: quizData.washFrequency == "Daily") {
                    quizData.washFrequency = "Daily"
                    triggerSelectionHaptic()
                }
                optionButton(option: "📅 Every 2-3 days", isSelected: quizData.washFrequency == "Every 2-3 days") {
                    quizData.washFrequency = "Every 2-3 days"
                    triggerSelectionHaptic()
                }
                optionButton(option: "🗓️ Weekly", isSelected: quizData.washFrequency == "Weekly") {
                    quizData.washFrequency = "Weekly"
                    triggerSelectionHaptic()
                }
                optionButton(option: "⏰ Less often", isSelected: quizData.washFrequency == "Less often") {
                    quizData.washFrequency = "Less often"
                    triggerSelectionHaptic()
                }
                Spacer()
                Spacer()
            }
        }
    }
    
    @ViewBuilder
    var scalpConditionQuestionView: some View {
        questionView(title: stateMachine.currentQuestion.title, description: stateMachine.currentQuestion.description) {
            VStack(spacing: 15) {
                Spacer()
                Spacer()
                optionButton(option: "🏜️ Dry", isSelected: quizData.scalpCondition == "Dry") {
                    quizData.scalpCondition = "Dry"
                    triggerSelectionHaptic()
                }
                optionButton(option: "💧 Oily", isSelected: quizData.scalpCondition == "Oily") {
                    quizData.scalpCondition = "Oily"
                    triggerSelectionHaptic()
                }
                optionButton(option: "😌 Normal", isSelected: quizData.scalpCondition == "Normal") {
                    quizData.scalpCondition = "Normal"
                    triggerSelectionHaptic()
                }
                optionButton(option: "❄️ Flaky", isSelected: quizData.scalpCondition == "Flaky") {
                    quizData.scalpCondition = "Flaky"
                    triggerSelectionHaptic()
                }
                optionButton(option: "😰 Sensitive", isSelected: quizData.scalpCondition == "Sensitive") {
                    quizData.scalpCondition = "Sensitive"
                    triggerSelectionHaptic()
                }
                Spacer()
                Spacer()
            }
        }
    }
    
    @ViewBuilder
    var heardFromQuestionView: some View {
        questionView(title: stateMachine.currentQuestion.title, description: stateMachine.currentQuestion.description) {
            VStack(spacing: 15) {
                HStack {
                    Text("Select up to 3 sources")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.gray)
                    Spacer()
                    Text("\(quizData.heardFromSources.count)/3")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(quizData.heardFromSources.count >= 3 ? .orange : .gray)
                }
                .padding(.bottom, 10)
                
                ForEach(heardFromOptions, id: \.self) { option in
                    socialMediaButton(option: option, isSelected: quizData.heardFromSources.contains(option), isDisabled: !quizData.heardFromSources.contains(option) && quizData.heardFromSources.count >= 3) {
                        quizData.heardFromSources.toggle(option)
                    }
                }
            }
        }
    }
    
    // MARK: - Helper Functions
    
    @ViewBuilder
    func questionView<Content: View>(title: String, description: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 25) {
            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.black)
                
                if let description = description {
                    Text(description)
                        .font(.system(size: 18))
                        .foregroundColor(.gray)
                }
            }
            .padding(.bottom, 20)
            
            content()
        }
    }
    
    func optionButton(option: String, isSelected: Bool, isDisabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: {
            if !isDisabled {
                action()
                triggerSelectionHaptic()
            }
        }) {
            HStack {
                Text(option)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(isDisabled ? .gray : .black)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.black)
                }
            }
            .padding(.vertical, 22)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.black.opacity(0.1) : (isDisabled ? Color.gray.opacity(0.05) : Color.white))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.black : (isDisabled ? Color.gray.opacity(0.2) : Color.gray.opacity(0.3)), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isDisabled)
    }
    
    func socialMediaButton(option: String, isSelected: Bool, isDisabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: {
            if !isDisabled {
                action()
                triggerSelectionHaptic()
            }
        }) {
            HStack {
                platformIcon(for: option)
                Text(option)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(isDisabled ? .gray : .black)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.black)
                }
            }
            .padding(.vertical, 22)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.black.opacity(0.1) : (isDisabled ? Color.gray.opacity(0.05) : Color.white))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.black : (isDisabled ? Color.gray.opacity(0.2) : Color.gray.opacity(0.3)), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isDisabled)
    }
    
    func platformIcon(for platform: String) -> some View {
        Group {
            switch platform {
            case "Tiktok":
                Image("TiktokIcon")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 24, height: 24)
                    .padding(.trailing, 8)
            case "Instagram":
                Image("InstagramIcon")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 24, height: 24)
                    .padding(.trailing, 8)
            case "Youtube":
                Image("YoutubeIcon")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 26, height: 26)
                    .padding(.trailing, 8)
            case "Facebook":
                Image("FacebookIcon")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 24, height: 24)
                    .padding(.trailing, 8)
            case "Friends/Family":
                Image("FriendIcon")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 24, height: 24)
                    .padding(.trailing, 8)
            case "Other":
                Image("OtherIcon")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 24, height: 24)
                    .padding(.trailing, 8)
            default:
                Image(systemName: "questionmark")
                    .foregroundColor(.black)
                    .frame(width: 24, height: 24)
                    .padding(.trailing, 8)
            }
        }
    }
    
    // MARK: - Haptic Functions
    
    func triggerSelectionHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
    }
    
    func triggerNavigationHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
    
    // MARK: - Page Views
    
    func ratingPageView() -> some View {
        VStack(spacing: 28) {
            Text("Leave a rating")
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 10)
            
            HStack(spacing: 8) {
                ForEach(0..<5) { _ in
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .font(.system(size: 28))
                }
            }
            .padding(.bottom, 4)
            
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: "laurel.leading")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 48, height: 48)
                    .foregroundColor(.gray.opacity(0.4))
                VStack(spacing: 2) {
                    Text("#1 AI\nHair App")
                        .font(.system(size: 20, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .foregroundColor(.gray)
                }
                Image(systemName: "laurel.trailing")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 48, height: 48)
                    .foregroundColor(.gray.opacity(0.4))
            }
            
            VStack(alignment: .center, spacing: 8) {
                Text("Trusted by")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity, alignment: .center)
                HStack(spacing: -12) {
                    ForEach(["1pfp", "2pfp", "3pfp", "4pfp"], id: \.self) { name in
                        Image(name)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 38, height: 38)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                            .shadow(radius: 1)
                    }
                    Text("1000+ people")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.black)
                        .padding(.leading, 12)
                        .padding(.trailing, 16)
                }
                .frame(maxWidth: .infinity, alignment: .center)
            }
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text("Jessica M.")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.black)
                        HStack(spacing: 2) {
                            ForEach(0..<5) { _ in
                                Image(systemName: "star.fill")
                                    .foregroundColor(.yellow)
                                    .font(.system(size: 18))
                            }
                        }
                    }
                    Text("Absolutely love this app! The recommendations are spot on and my hair has never felt healthier. The scan feature is super easy to use.")
                        .font(.system(size: 16))
                        .foregroundColor(.gray)
                }
                .padding(16)
                .background(Color.gray.opacity(0.08))
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text("Marcus T.")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.black)
                        HStack(spacing: 2) {
                            ForEach(0..<5) { _ in
                                Image(systemName: "star.fill")
                                    .foregroundColor(.yellow)
                                    .font(.system(size: 18))
                            }
                        }
                    }
                    Text("I was skeptical at first, but the AI really works! My hair routine is now personalized and effective. Highly recommend to anyone serious about hair care.")
                        .font(.system(size: 16))
                        .foregroundColor(.gray)
                }
                .padding(16)
                .background(Color.gray.opacity(0.08))
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
            }
            .padding(.top, 8)
            
            Button(action: {
                if let url = URL(string: "https://apps.apple.com/app/idYOUR_APP_ID") {
                    UIApplication.shared.open(url)
                }
            }) {
                Text("Leave a full review on the App Store")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.blue)
                    .padding(.top, -18)
            }
        }
        .padding(.horizontal, 20)
        .onAppear {
            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                SKStoreReviewController.requestReview(in: scene)
            }
        }
    }

    func notificationPageView() -> some View {
        VStack(spacing: 30) {
            VStack(spacing: 20) {
                Image(systemName: "bell.badge.fill")
                    .resizable()
                    .frame(width: 60, height: 60)
                    .foregroundColor(.black)
                    .padding(20)
                    .background(Color.gray.opacity(0.1))
                    .clipShape(Circle())
                
                Text("Stay on Track")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.black)
            }
            
            VStack(spacing: 20) {
                notificationBenefitRow(icon: "calendar", title: "Daily Routine", description: "Get reminders for your personalized hair care routine")
                notificationBenefitRow(icon: "chart.line.uptrend.xyaxis", title: "Track Progress", description: "See your hair transformation journey")
                notificationBenefitRow(icon: "bell.badge", title: "Smart Alerts", description: "Receive personalized tips and product recommendations")
            }
            .padding(.vertical, 20)
            
            Spacer()
            
            VStack(spacing: 10) {
                Button(action: {
                    notificationButtonPressed = true
                    
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
                        DispatchQueue.main.async {
                            self.notificationPermissionGranted = granted
                            self.notificationButtonPressed = false
                            
                            if granted {
                                triggerSelectionHaptic()
                            } else {
                                print("Notification permission denied: \(error?.localizedDescription ?? "Unknown error")")
                            }
                        }
                    }
                }) {
                    HStack {
                        if notificationButtonPressed {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.8)
                        } else if notificationPermissionGranted {
                            Image(systemName: "checkmark")
                                .font(.system(size: 18, weight: .semibold))
                        } else {
                            Image(systemName: "bell.badge")
                                .font(.system(size: 18, weight: .semibold))
                        }
                        
                        Text(notificationPermissionGranted ? "Notifications Enabled" : "Enable Notifications")
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(
                        notificationPermissionGranted ? Color.green :
                        notificationButtonPressed ? Color.gray : Color.black
                    )
                    .cornerRadius(28)
                }
                .disabled(notificationButtonPressed || notificationPermissionGranted)
                
                if !notificationPermissionGranted && !notificationButtonPressed {
                    Text("👆")
                        .font(.system(size: 40))
                        .offset(y: isAnimating ? -10 : 0)
                        .animation(
                            Animation.easeInOut(duration: 1.0)
                                .repeatForever(autoreverses: true),
                            value: isAnimating
                        )
                        .onAppear {
                            isAnimating = true
                        }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .background(Color.white)
        .cornerRadius(24)
        .padding(.vertical, 20)
    }
    
    func notificationBenefitRow(icon: String, title: String, description: String) -> some View {
        HStack(spacing: 15) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(.black)
                .frame(width: 40, height: 40)
                .background(Color.gray.opacity(0.1))
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.black)
                Text(description)
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
            }
            
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private func checkNotificationPermission() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.notificationPermissionGranted = (settings.authorizationStatus == .authorized)
            }
        }
    }
}

struct QuizView_Previews: PreviewProvider {
    static var previews: some View {
        QuizView()
    }
}
