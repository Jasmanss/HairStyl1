import SwiftUI

struct RoutineView: View {
    @State private var selectedDay = Calendar.current.component(.weekday, from: Date()) - 1 // Today is initially selected
    @State private var morningRoutineCompleted = false
    @State private var eveningRoutineCompleted = false
    @State private var currentStreak = 0 // No sample data
    @State private var completedSteps: Set<String> = []
    @State private var weekProgress: [Bool] = Array(repeating: false, count: 7)
    @StateObject private var userDataManager = UserDataManager.shared
    
    let days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    
    // Daily motivational messages
    let dailyMotivations = [
        "Start your week with self-care", // Sunday
        "Fresh Monday, fresh start", // Monday
        "Keep the momentum going strong", // Tuesday
        "Midweek balance and restoration", // Wednesday
        "Almost there, stay consistent", // Thursday
        "Friday vibes, weekend ready", // Friday
        "Weekend wellness routine" // Saturday
    ]
    
    // Generate real-time day numbers for the current week
    var dayNumbers: [String] {
        let today = Date()
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: today) // 1 = Sunday, 2 = Monday, etc.
        let startOfWeek = calendar.date(byAdding: .day, value: -(weekday - 1), to: today)!
        
        return (0..<7).map { dayOffset in
            let date = calendar.date(byAdding: .day, value: dayOffset, to: startOfWeek)!
            let dayFormatter = DateFormatter()
            dayFormatter.dateFormat = "dd"
            return dayFormatter.string(from: date)
        }
    }
    
    // Empty routines for each day - no sample data
    let dayRoutines = [
        // Sunday
        DayRoutine(
            title: "No Routine Available",
            objective: "Complete a scan to get your personalized hair care routine.",
            emoji: "📋",
            difficulty: "Not Set",
            estimatedTime: "Not Set",
            morningRoutine: [],
            eveningRoutine: []
        ),
        // Monday
        DayRoutine(
            title: "No Routine Available",
            objective: "Complete a scan to get your personalized hair care routine.",
            emoji: "📋",
            difficulty: "Not Set",
            estimatedTime: "Not Set",
            morningRoutine: [],
            eveningRoutine: []
        ),
        // Tuesday
        DayRoutine(
            title: "No Routine Available",
            objective: "Complete a scan to get your personalized hair care routine.",
            emoji: "📋",
            difficulty: "Not Set",
            estimatedTime: "Not Set",
            morningRoutine: [],
            eveningRoutine: []
        ),
        // Wednesday
        DayRoutine(
            title: "No Routine Available",
            objective: "Complete a scan to get your personalized hair care routine.",
            emoji: "📋",
            difficulty: "Not Set",
            estimatedTime: "Not Set",
            morningRoutine: [],
            eveningRoutine: []
        ),
        // Thursday
        DayRoutine(
            title: "No Routine Available",
            objective: "Complete a scan to get your personalized hair care routine.",
            emoji: "📋",
            difficulty: "Not Set",
            estimatedTime: "Not Set",
            morningRoutine: [],
            eveningRoutine: []
        ),
        // Friday
        DayRoutine(
            title: "No Routine Available",
            objective: "Complete a scan to get your personalized hair care routine.",
            emoji: "📋",
            difficulty: "Not Set",
            estimatedTime: "Not Set",
            morningRoutine: [],
            eveningRoutine: []
        ),
        // Saturday
        DayRoutine(
            title: "No Routine Available",
            objective: "Complete a scan to get your personalized hair care routine.",
            emoji: "📋",
            difficulty: "Not Set",
            estimatedTime: "Not Set",
            morningRoutine: [],
            eveningRoutine: []
        )
    ]
    
    // Function to get greeting based on time of day
    func getGreeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        let firstName = userDataManager.userData?.firstName ?? "there"
        
        if hour >= 0 && hour < 12 {
            return "Good morning, \(firstName)! ☀️"
        } else if hour >= 12 && hour < 17 {
            return "Good afternoon, \(firstName)! 🌤️"
        } else {
            return "Good evening, \(firstName)! 🌙"
        }
    }
    
    func getDifficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Easy": return .black
        case "Medium": return .orange
        case "Hard": return .red
        default: return .gray
        }
    }
    
    func toggleStepCompletion(_ stepId: String) {
        if completedSteps.contains(stepId) {
            completedSteps.remove(stepId)
        } else {
            completedSteps.insert(stepId)
        }
        
        // Check if routine is completed
        let allMorningSteps = dayRoutines[selectedDay].morningRoutine.map { $0.id }
        let allEveningSteps = dayRoutines[selectedDay].eveningRoutine.map { $0.id }
        
        morningRoutineCompleted = allMorningSteps.allSatisfy { completedSteps.contains($0) }
        eveningRoutineCompleted = allEveningSteps.allSatisfy { completedSteps.contains($0) }
        
        // Update weekly progress
        if morningRoutineCompleted && eveningRoutineCompleted {
            weekProgress[selectedDay] = true
            if !weekProgress[selectedDay] {
                currentStreak += 1
            }
        } else {
            weekProgress[selectedDay] = false
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header with greeting and streak
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(getGreeting())
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.black)
                            
                            Text(dailyMotivations[selectedDay])
                                .font(.system(size: 16))
                                .foregroundColor(.gray)
                        }
                        
                        Spacer()
                        
                        // Streak indicator in top right
                        HStack(spacing: 6) {
                            Text("🔥")
                                .font(.system(size: 20))
                            Text("\(currentStreak)")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(.orange)
                        }
                    }
                }
                .padding(.horizontal, 20)
                
                // Day selector
                VStack(alignment: .leading, spacing: 8) {
                    Text("Select Day")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 20)
                    
                    HStack(spacing: 8) {
                        ForEach(0..<7) { index in
                            DaySelectionView(
                                dayName: days[index],
                                dayNumber: dayNumbers[index],
                                isSelected: selectedDay == index,
                                isCompleted: weekProgress[index],
                                dayIndex: index
                            )
                            .onTapGesture {
                                withAnimation(.spring(response: 0.3)) {
                                    selectedDay = index
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                
                // Objective card
                ObjectiveCardView(
                    routine: dayRoutines[selectedDay],
                    dayIndex: selectedDay
                )
                
                // Morning routine section
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("Morning Routine")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.black)
                        
                        Spacer()
                        
                        if morningRoutineCompleted {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.system(size: 20))
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    if dayRoutines[selectedDay].morningRoutine.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "sun.max")
                                .font(.system(size: 40))
                                .foregroundColor(.gray)
                            
                            Text("No morning routine available")
                                .font(.system(size: 16))
                                .foregroundColor(.gray)
                            
                            Text("Complete a hair scan to get your personalized morning routine")
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.white)
                                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                        )
                        .padding(.horizontal, 20)
                    } else {
                        VStack(spacing: 12) {
                            ForEach(dayRoutines[selectedDay].morningRoutine, id: \.id) { step in
                                StepView(
                                    step: step,
                                    isCompleted: completedSteps.contains(step.id),
                                    onToggle: {
                                        toggleStepCompletion(step.id)
                                    }
                                )
                            }
                        }
                    }
                }
                
                // Evening routine section
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("Evening Routine")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.black)
                        
                        Spacer()
                        
                        if eveningRoutineCompleted {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.system(size: 20))
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    if dayRoutines[selectedDay].eveningRoutine.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "moon")
                                .font(.system(size: 40))
                                .foregroundColor(.gray)
                            
                            Text("No evening routine available")
                                .font(.system(size: 16))
                                .foregroundColor(.gray)
                            
                            Text("Complete a hair scan to get your personalized evening routine")
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.white)
                                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                        )
                        .padding(.horizontal, 20)
                    } else {
                        VStack(spacing: 12) {
                            ForEach(dayRoutines[selectedDay].eveningRoutine, id: \.id) { step in
                                StepView(
                                    step: step,
                                    isCompleted: completedSteps.contains(step.id),
                                    onToggle: {
                                        toggleStepCompletion(step.id)
                                    }
                                )
                            }
                        }
                    }
                }
                
                Spacer()
                    .frame(height: 40)
            }
        }
        .background(Color.white)
        .onAppear {
            // Load user data if not already loaded
            if !userDataManager.isLoaded {
                Task {
                    await userDataManager.loadUserData()
                }
            }
        }
    }
}

// MARK: - Components

struct DaySelectionView: View {
    let dayName: String
    let dayNumber: String
    let isSelected: Bool
    let isCompleted: Bool
    let dayIndex: Int
    
    // Darker colors with black as base for each day
    let dayColors: [Color] = [
        Color(red: 0.05, green: 0.05, blue: 0.1),   // Sunday - Near Black with blue tint
        Color(red: 0.1, green: 0.05, blue: 0.05),   // Monday - Near Black with red tint
        Color(red: 0.05, green: 0.1, blue: 0.05),   // Tuesday - Near Black with green tint
        Color(red: 0.1, green: 0.08, blue: 0.05),   // Wednesday - Near Black with brown tint
        Color(red: 0.05, green: 0.08, blue: 0.1),   // Thursday - Near Black with blue-gray tint
        Color(red: 0.08, green: 0.1, blue: 0.05),   // Friday - Near Black with olive tint
        Color.black                                  // Saturday - Pure Black
    ]
    
    var body: some View {
        VStack(spacing: 6) {
            if isCompleted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.system(size: 12))
            } else {
                Circle()
                    .fill(Color.clear)
                    .frame(width: 12, height: 12)
            }
            
            Text(dayName)
                .font(.system(size: 12))
                .foregroundColor(isSelected ? .white : .gray)
            
            Text(dayNumber)
                .font(.system(size: 18, weight: isSelected ? .bold : .regular))
                .foregroundColor(isSelected ? .white : .gray)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: 80)
        .background(
            Group {
                if isSelected {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(dayColors[dayIndex])
                } else if isCompleted {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.black.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.black.opacity(0.3), lineWidth: 1)
                        )
                }
            }
        )
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

struct ObjectiveCardView: View {
    let routine: DayRoutine
    let dayIndex: Int
    
    // Darker gradients with black as primary color
    let dayGradients: [(start: Color, end: Color)] = [
        (start: Color.black, end: Color(red: 0.1, green: 0.1, blue: 0.2)),   // Sunday - Black to dark blue
        (start: Color.black, end: Color(red: 0.2, green: 0.1, blue: 0.1)),   // Monday - Black to dark red
        (start: Color.black, end: Color(red: 0.1, green: 0.2, blue: 0.1)),   // Tuesday - Black to dark green
        (start: Color.black, end: Color(red: 0.2, green: 0.15, blue: 0.1)),  // Wednesday - Black to dark brown
        (start: Color.black, end: Color(red: 0.1, green: 0.15, blue: 0.2)),  // Thursday - Black to dark blue-gray
        (start: Color.black, end: Color(red: 0.15, green: 0.2, blue: 0.1)),  // Friday - Black to dark olive
        (start: Color.black, end: Color(red: 0.15, green: 0.15, blue: 0.15)) // Saturday - Black to dark gray
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(routine.emoji)
                    .font(.system(size: 30))
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(routine.title)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                    
                    HStack {
                        Label(routine.difficulty, systemImage: "gauge")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.9))
                        
                        Spacer()
                        
                        Label(routine.estimatedTime, systemImage: "clock")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.9))
                    }
                }
                
                Spacer()
            }
            
            Text("Today's Focus")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
            
            Text(routine.objective)
                .font(.system(size: 16))
                .foregroundColor(.white)
                .lineSpacing(4)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [dayGradients[dayIndex].start, dayGradients[dayIndex].end]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(20)
        .padding(.horizontal, 20)
        .shadow(color: Color.black.opacity(0.4), radius: 12, x: 0, y: 6)
    }
}

struct RoutineSection: View {
    let title: String
    let steps: [RoutineStep]
    let iconName: String
    @Binding var isCompleted: Bool
    @Binding var completedSteps: Set<String>
    let onStepToggle: (String) -> Void
    
    var completedCount: Int {
        steps.filter { completedSteps.contains($0.id) }.count
    }
    
    var progressPercentage: Double {
        Double(completedCount) / Double(steps.count)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: iconName)
                    .font(.system(size: 18))
                    .foregroundColor(.black)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.black)
                    
                    Text("\(completedCount)/\(steps.count) steps")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                // Progress circle
                ZStack {
                    Circle()
                        .stroke(Color.gray.opacity(0.3), lineWidth: 3)
                        .frame(width: 24, height: 24)
                    
                    Circle()
                        .trim(from: 0, to: Double(completedCount) / Double(steps.count))
                        .stroke(Color.black, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 24, height: 24)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut, value: completedCount)
                }
            }
            .padding(.horizontal, 20)
            
            VStack(spacing: 8) {
                ForEach(steps, id: \.id) { step in
                    StepView(
                        step: step,
                        isCompleted: completedSteps.contains(step.id),
                        onToggle: { onStepToggle(step.id) }
                    )
                }
                
                // Complete all button
                Button(action: {
                    if isCompleted {
                        // Mark all as incomplete
                        for step in steps {
                            if completedSteps.contains(step.id) {
                                onStepToggle(step.id)
                            }
                        }
                    } else {
                        // Mark all as complete
                        for step in steps {
                            if !completedSteps.contains(step.id) {
                                onStepToggle(step.id)
                            }
                        }
                    }
                }) {
                    HStack {
                        Image(systemName: isCompleted ? "arrow.counterclockwise" : "checkmark.circle.fill")
                            .font(.system(size: 16))
                        
                        Text(isCompleted ? "Reset All Steps" : "Complete All Steps")
                            .font(.system(size: 16, weight: .medium))
                        
                        Spacer()
                    }
                    .foregroundColor(.white)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(
                        LinearGradient(
                            colors: isCompleted ? [.gray.opacity(0.6), .gray.opacity(0.4)] : [.black, Color(red: 0.15, green: 0.15, blue: 0.15)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.4), radius: 6, x: 0, y: 3)
                }
                .padding(.top, 8)
                .padding(.horizontal, 16)
                .scaleEffect(isCompleted ? 0.98 : 1.0)
                .animation(.spring(response: 0.3), value: isCompleted)
            }
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
            )
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity) // This ensures both sections take full width
        }
    }
}

struct StepView: View {
    let step: RoutineStep
    let isCompleted: Bool
    let onToggle: () -> Void
    
    var body: some View {
        Button(action: onToggle) {
            HStack(alignment: .top, spacing: 12) {
                // Completion indicator
                ZStack {
                    Circle()
                        .fill(isCompleted ? Color.black : Color.gray.opacity(0.2))
                        .frame(width: 24, height: 24)
                    
                    if isCompleted {
                        Image(systemName: "checkmark")
                            .foregroundColor(.white)
                            .font(.system(size: 12, weight: .bold))
                    } else {
                        Circle()
                            .stroke(Color.gray.opacity(0.5), lineWidth: 2)
                            .frame(width: 24, height: 24)
                    }
                }
                .scaleEffect(isCompleted ? 1.1 : 1.0)
                .animation(.spring(response: 0.3), value: isCompleted)
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(step.description)
                            .font(.system(size: 16))
                            .foregroundColor(.black)
                            .strikethrough(isCompleted)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        Spacer()
                    }
                    
                    if step.isImportant {
                        Text("Important")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.1))
                            .cornerRadius(4)
                    }
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isCompleted ? Color.black.opacity(0.05) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isCompleted ? Color.black.opacity(0.2) : Color.clear, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Data Models

struct DayRoutine {
    let title: String
    let objective: String
    let emoji: String
    let difficulty: String
    let estimatedTime: String
    let morningRoutine: [RoutineStep]
    let eveningRoutine: [RoutineStep]
}

struct RoutineStep {
    let id: String
    let description: String
    let isImportant: Bool
}