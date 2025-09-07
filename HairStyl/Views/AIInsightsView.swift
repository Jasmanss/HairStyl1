import SwiftUI

struct AIInsightsView: View {
    @State private var animateProgress = false
    @State private var isPressed = false
    @State private var showDetailedScore = false
    @StateObject private var userDataManager = UserDataManager.shared
    @StateObject private var faceShapeService = FaceShapeAnalysisService.shared
    
    // Dark theme that matches your other pages
    private let theme: (gradient: LinearGradient, color: Color) = (
        gradient: LinearGradient(
            colors: [Color(hex: "2C3E50"), Color(hex: "34495E"), Color(hex: "3A4A5C")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        ),
        color: Color(hex: "2C3E50")
    )

    private var aiInsightsResults: [[String: Any]] {
        guard let analysis = faceShapeService.currentFaceAnalysis else {
            return [
                ["title": "Jawline", "type": "score", "value": 0],
                ["title": "Cheekbones", "type": "score", "value": 0],
                ["title": "Forehead", "type": "score", "value": 0],
                ["title": "Symmetry", "type": "score", "value": 0]
            ]
        }
        
        return [
            ["title": "Jawline", "type": "score", "value": analysis.jawlineScore],
            ["title": "Cheekbones", "type": "score", "value": analysis.cheekboneScore],
            ["title": "Forehead", "type": "score", "value": analysis.foreheadScore],
            ["title": "Symmetry", "type": "score", "value": analysis.symmetryScore]
        ]
    }
    
    var overallScore: Int {
        let scores = aiInsightsResults.compactMap { $0["value"] as? Int }
        return scores.isEmpty ? 0 : scores.reduce(0, +) / scores.count
    }
    
    var overallScoreText: String {
        let average = overallScore
        switch average {
        case 85...: return "Excellent"
        case 70...: return "Great"
        case 55...: return "Good"
        case 40...: return "Fair"
        default: return "Poor"
        }
    }
    
    var faceShapeText: String {
        guard let analysis = faceShapeService.currentFaceAnalysis else {
            return "Not Available"
        }
        return analysis.faceShape.rawValue
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Main Score Card
                MainScoreCard(
                    overallScore: overallScore,
                    overallScoreText: overallScoreText,
                    theme: theme,
                    animateProgress: $animateProgress,
                    showDetailedScore: $showDetailedScore,
                    results: aiInsightsResults,
                    faceShape: faceShapeText
                )
                
                // Quick Stats Grid
                QuickStatsGrid(theme: theme, faceShape: faceShapeText)
                
                // Style Recommendations
                StyleRecommendations(theme: theme, faceShape: faceShapeText)
                
                // Fade Types
                FadeRecommendations(theme: theme, faceShape: faceShapeText)
                
                // Product Suggestions
                ProductSuggestions(theme: theme, faceShape: faceShapeText)
            }
            .padding(.vertical, 16)
        }
        .background(Color(hex: "F8F9FA"))
        .onAppear {
            // Load stored face analysis result
            faceShapeService.loadStoredFaceAnalysisResult()
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation { animateProgress = true }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("AnalysisCompleted"))) { _ in
            // Refresh the view when new analysis is completed
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation { animateProgress = true }
            }
        }
    }
}

// MARK: - Main Score Card
struct MainScoreCard: View {
    let overallScore: Int
    let overallScoreText: String
    let theme: (gradient: LinearGradient, color: Color)
    @Binding var animateProgress: Bool
    @Binding var showDetailedScore: Bool
    let results: [[String: Any]]
    let faceShape: String
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Face Analysis")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                    
                    HStack(spacing: 8) {
                        Text(overallScoreText)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(theme.color)
                        
                        Text("• \(overallScore)%")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.black)
                    }
                    
                    if faceShape != "Not Available" {
                        Text("Face Shape: \(faceShape)")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.gray)
                            .padding(.top, 2)
                    }
                }
                
                Spacer()
                
                // Circular Progress - Updated to match BeardResultsView size
                Button(action: {
                    withAnimation(.spring()) {
                        showDetailedScore.toggle()
                    }
                }) {
                    ZStack {
                        Circle()
                            .stroke(Color.gray.opacity(0.1), lineWidth: 6)
                            .frame(width: 50, height: 50)
                        
                        Circle()
                            .trim(from: 0, to: animateProgress ? Double(overallScore) / 100.0 : 0)
                            .stroke(theme.gradient, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            .frame(width: 50, height: 50)
                            .rotationEffect(.degrees(-90))
                            .animation(.easeOut(duration: 1.2), value: animateProgress)
                        
                        Text("\(overallScore)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(theme.color)
                    }
                }
            }
            
            // Detailed Breakdown
            if showDetailedScore {
                VStack(spacing: 8) {
                    ForEach(results.indices, id: \.self) { index in
                        let result = results[index]
                        if let title = result["title"] as? String,
                           let value = result["value"] as? Int {
                            HStack {
                                Text(title)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.black)
                                
                                Spacer()
                                
                                // Mini progress bar
                                HStack(spacing: 4) {
                                    Rectangle()
                                        .fill(theme.color.opacity(value >= 20 ? 1 : 0.2))
                                        .frame(width: 4, height: 12)
                                        .cornerRadius(2)
                                    Rectangle()
                                        .fill(theme.color.opacity(value >= 40 ? 1 : 0.2))
                                        .frame(width: 4, height: 12)
                                        .cornerRadius(2)
                                    Rectangle()
                                        .fill(theme.color.opacity(value >= 60 ? 1 : 0.2))
                                        .frame(width: 4, height: 12)
                                        .cornerRadius(2)
                                    Rectangle()
                                        .fill(theme.color.opacity(value >= 80 ? 1 : 0.2))
                                        .frame(width: 4, height: 12)
                                        .cornerRadius(2)
                                    Rectangle()
                                        .fill(theme.color.opacity(value >= 95 ? 1 : 0.2))
                                        .frame(width: 4, height: 12)
                                        .cornerRadius(2)
                                }
                                
                                Text("\(value)%")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(theme.color)
                                    .frame(width: 32)
                            }
                        }
                    }
                }
                .padding(.top, 8)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
        .padding(.horizontal, 16)
    }
}

// MARK: - Quick Stats Grid
struct QuickStatsGrid: View {
    let theme: (gradient: LinearGradient, color: Color)
    let faceShape: String
    
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
            StatCard(icon: "face.smiling", title: "Face Shape", value: faceShape, theme: theme)
            StatCard(icon: "flame", title: "Trend Match", value: "92%", theme: theme)
            StatCard(icon: "calendar", title: "Maintenance", value: "Medium", theme: theme)
            StatCard(icon: "star", title: "Style Score", value: "87%", theme: theme)
        }
        .padding(.horizontal, 16)
    }
}

struct StatCard: View {
    let icon: String
    let title: String
    let value: String
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .medium))
                .foregroundColor(theme.color)
            
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.black)
            
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.black)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Style Recommendations
struct StyleRecommendations: View {
    let theme: (gradient: LinearGradient, color: Color)
    let faceShape: String
    @StateObject private var userDataManager = UserDataManager.shared
    
    private var shouldShowBeardStyles: Bool {
        guard let userData = userDataManager.userData else { return true }
        return userData.gender?.lowercased() == "male" && (userData.hasFacialHair ?? false)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "scissors")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(theme.color)
                
                Text("Recommended Styles")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
            }
            .padding(.horizontal, 16)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if shouldShowBeardStyles {
                        // Beard styles for males with beard
                        StyleCard(name: "Textured Crop", match: "95%", subtitle: "Low maintenance", theme: theme)
                        StyleCard(name: "Modern Quiff", match: "88%", subtitle: "Classic style", theme: theme)
                        StyleCard(name: "Side Part Fade", match: "92%", subtitle: "Professional", theme: theme)
                        StyleCard(name: "Buzz Cut", match: "85%", subtitle: "Minimal upkeep", theme: theme)
                    } else {
                        // Hair styles for females and males without beard
                        StyleCard(name: "Layered Bob", match: "95%", subtitle: "Volume & movement", theme: theme)
                        StyleCard(name: "Side Sweep", match: "88%", subtitle: "Elegant style", theme: theme)
                        StyleCard(name: "Pixie Cut", match: "92%", subtitle: "Short & sassy", theme: theme)
                        StyleCard(name: "Long Layers", match: "85%", subtitle: "Natural flow", theme: theme)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }
}

struct StyleCard: View {
    let name: String
    let match: String
    let subtitle: String
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 8) {
            // Simple text box instead of icon
            Rectangle()
                .fill(theme.gradient)
                .frame(width: 80, height: 80)
                .cornerRadius(12)
                .overlay(
                    VStack(spacing: 4) {
                        Text(name)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                    }
                    .padding(8)
                )
            
            Text(subtitle)
                .font(.system(size: 10, weight: .regular))
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
            
            Text(match)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(theme.color)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(theme.color.opacity(0.1))
                .cornerRadius(8)
        }
        .frame(width: 100)
        .padding(.vertical, 12)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Fade Recommendations
struct FadeRecommendations: View {
    let theme: (gradient: LinearGradient, color: Color)
    let faceShape: String
    @StateObject private var userDataManager = UserDataManager.shared
    
    private var shouldShowBeardFades: Bool {
        guard let userData = userDataManager.userData else { return true }
        return userData.gender?.lowercased() == "male" && (userData.hasFacialHair ?? false)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "waveform")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(theme.color)
                
                Text(shouldShowBeardFades ? "Fade Types" : "Style Types")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
            }
            .padding(.horizontal, 16)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if shouldShowBeardFades {
                        // Beard fade types for males with beard
                        FadeCard(name: "High Fade", match: "92%", description: "Sharp & clean", theme: theme)
                        FadeCard(name: "Mid Fade", match: "88%", description: "Balanced look", theme: theme)
                        FadeCard(name: "Low Fade", match: "85%", description: "Subtle blend", theme: theme)
                        FadeCard(name: "Skin Fade", match: "90%", description: "Ultra crisp", theme: theme)
                        FadeCard(name: "Drop Fade", match: "87%", description: "Curved style", theme: theme)
                    } else {
                        // Hair style types for females and males without beard
                        FadeCard(name: "Layered Cut", match: "92%", description: "Volume & movement", theme: theme)
                        FadeCard(name: "Bob Style", match: "88%", description: "Classic & clean", theme: theme)
                        FadeCard(name: "Pixie Cut", match: "85%", description: "Short & sassy", theme: theme)
                        FadeCard(name: "Long Layers", match: "90%", description: "Natural flow", theme: theme)
                        FadeCard(name: "Side Sweep", match: "87%", description: "Elegant style", theme: theme)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }
}

struct FadeCard: View {
    let name: String
    let match: String
    let description: String
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 8) {
            // Simple text box instead of fade visualization
            Rectangle()
                .fill(theme.gradient)
                .frame(width: 80, height: 80)
                .cornerRadius(12)
                .overlay(
                    VStack(spacing: 4) {
                        Text(name)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                    }
                    .padding(8)
                )
            
            Text(description)
                .font(.system(size: 10, weight: .regular))
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
            
            Text(match)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(theme.color)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(theme.color.opacity(0.1))
                .cornerRadius(8)
        }
        .frame(width: 100)
        .padding(.vertical, 12)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Product Suggestions
struct ProductSuggestions: View {
    let theme: (gradient: LinearGradient, color: Color)
    let faceShape: String
    @StateObject private var userDataManager = UserDataManager.shared
    
    private var shouldShowBeardProducts: Bool {
        guard let userData = userDataManager.userData else { return true }
        return userData.gender?.lowercased() == "male" && (userData.hasFacialHair ?? false)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "bag")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(theme.color)
                
                Text("Recommended Products")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
            }
            .padding(.horizontal, 16)
            
            VStack(spacing: 8) {
                ProductCard(name: "Texturizing Clay", category: "Styling", theme: theme)
                
                if shouldShowBeardProducts {
                    ProductCard(name: "Beard Oil", category: "Grooming", theme: theme)
                } else {
                    ProductCard(name: "Hair Serum", category: "Treatment", theme: theme)
                }
                
                ProductCard(name: "Volume Shampoo", category: "Care", theme: theme)
            }
            .padding(.horizontal, 16)
        }
    }
}

struct ProductCard: View {
    let name: String
    let category: String
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        HStack(spacing: 12) {
            // Product image placeholder
            Rectangle()
                .fill(theme.gradient)
                .frame(width: 44, height: 44)
                .cornerRadius(8)
                .overlay(
                    Image(systemName: "cube.box")
                        .font(.system(size: 18))
                        .foregroundColor(.white)
                )
            
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.black)
                
                Text(category)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Button(action: {}) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(theme.color)
            }
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
    }
}

struct AIInsightsView_Previews: PreviewProvider {
    static var previews: some View {
        AIInsightsView()
    }
}
