import SwiftUI

struct EyebrowResultsView: View {
    @State private var animateProgress = false
    @StateObject private var analysisService = AnalysisService.shared
    
    // Eyebrow-specific dark gradient theme
    private let theme: (gradient: LinearGradient, color: Color) = (
        gradient: LinearGradient(
            colors: [Color(hex: "1E3A5F"), Color(hex: "2C5282"), Color(hex: "3182CE")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        ),
        color: Color(hex: "1E3A5F")
    )
    
    private var results: [[String: Any]] {
        return analysisService.getEyebrowResults()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header Card
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Eyebrow Analysis")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.black)
                        
                        HStack(spacing: 8) {
                            Text(scoreText)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(theme.color)
                            
                            Text("• \(scoreValue)%")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.black)
                        }
                    }
                    
                    Spacer()
                    
                    ZStack {
                        Circle()
                            .stroke(Color.gray.opacity(0.1), lineWidth: 6)
                            .frame(width: 50, height: 50)
                        
                        Circle()
                            .trim(from: 0, to: animateProgress ? Double(scoreValue) / 100.0 : 0)
                            .stroke(theme.gradient, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            .frame(width: 50, height: 50)
                            .rotationEffect(.degrees(-90))
                            .animation(.easeOut(duration: 1.2), value: animateProgress)
                        
                        Text("\(scoreValue)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(theme.color)
                    }
                }
            }
            .padding(20)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            
            // Grid of Eyebrow Results
            ScrollView {
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 12) {
                    ForEach(0..<results.count, id: \.self) { index in
                        CompactEyebrowResultCard(
                            result: results[index],
                            theme: theme
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
        }
        .background(Color(hex: "F8F9FA"))
        .onAppear {
            // Refresh scan history to get latest data
            Task {
                await ScanHistoryService.shared.fetchScanHistory()
            }
            
            // Load stored eyebrow analysis results
            analysisService.loadStoredEyebrowAnalysisResults()
            
            // Ensure we have the latest results
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                analysisService.loadStoredEyebrowAnalysisResults()
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                animateProgress = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("AnalysisCompleted"))) { _ in
            // Refresh the view when new analysis is completed
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                analysisService.loadStoredEyebrowAnalysisResults()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation { animateProgress = true }
            }
        }
    }
    
    private var scoreValue: Int {
        let scores = results.compactMap { result -> Int? in
            if result["type"] as? String == "score" {
                return result["value"] as? Int
            }
            return nil
        }
        return scores.isEmpty ? 0 : scores.reduce(0, +) / scores.count
    }
    
    private var scoreText: String {
        switch scoreValue {
        case 85...: return "Excellent"
        case 70..<85: return "Great"
        case 55..<70: return "Good"
        case 40..<55: return "Fair"
        default: return "Poor"
        }
    }
}

// Compact result card with eyebrow-specific styling
struct CompactEyebrowResultCard: View {
    let result: [String: Any]
    let theme: (gradient: LinearGradient, color: Color)
    
    @State private var animateProgress = false
    @State private var showDetailPopup = false
    
    private var isScoreType: Bool {
        return result["type"] as? String == "score"
    }
    
    private var scoreValue: Int {
        return result["value"] as? Int ?? 0
    }
    
    private var labelValue: String {
        return result["valueLabel"] as? String ?? ""
    }
    
    private var title: String {
        return result["title"] as? String ?? ""
    }
    
    private var insight: String {
        return result["insight"] as? String ?? ""
    }
    
    private func getScoreText(_ score: Int) -> String {
        if score >= 85 { return "Excellent" }
        else if score >= 70 { return "Great" }
        else if score >= 55 { return "Good" }
        else if score >= 40 { return "Fair" }
        else { return "Poor" }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Compact header
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.black)
                .lineLimit(nil)
                .multilineTextAlignment(.leading)
            
            if isScoreType {
                // Score-based layout - more compact
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .bottom, spacing: 4) {
                        Text("\(scoreValue)%")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(theme.color)
                        
                        Text(getScoreText(scoreValue))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.black)
                    }
                    
                    // Eyebrow-specific gradient progress bar
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.gray.opacity(0.1))
                                .frame(height: 4)
                            
                            RoundedRectangle(cornerRadius: 2)
                                .fill(theme.gradient)
                                .frame(width: animateProgress ? geometry.size.width * (Double(scoreValue) / 100.0) : 0, height: 4)
                                .animation(.easeOut(duration: 1.0), value: animateProgress)
                        }
                    }
                    .frame(height: 4)
                    
                    Text(insight)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(theme.color.opacity(0.8))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            } else {
                // Label-based layout - more compact
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(labelValue)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(theme.gradient)
                            .cornerRadius(6)
                        
                        Spacer()
                    }
                    
                    Text(insight)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(theme.color.opacity(0.8))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            
            Spacer()
        }
        .padding(14)
        .frame(minHeight: 120, maxHeight: 120)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        .onTapGesture {
            showDetailPopup = true
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                animateProgress = true
            }
        }
        .onDisappear {
            animateProgress = false
        }
        .sheet(isPresented: $showDetailPopup) {
            EyebrowDetailPopupView(
                title: title,
                result: result,
                theme: theme,
                isScoreType: isScoreType,
                scoreValue: scoreValue,
                labelValue: labelValue,
                insight: insight,
                getScoreText: getScoreText
            )
        }
    }
}

struct EyebrowResultsView_Previews: PreviewProvider {
    static var previews: some View {
        EyebrowResultsView()
    }
}

// Detail popup view for showing full eyebrow analysis information
struct EyebrowDetailPopupView: View {
    let title: String
    let result: [String: Any]
    let theme: (gradient: LinearGradient, color: Color)
    let isScoreType: Bool
    let scoreValue: Int
    let labelValue: String
    let insight: String
    let getScoreText: (Int) -> String
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Enhanced header with better styling
                VStack(spacing: 20) {
                    // Title with enhanced styling
                    Text(title)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                        .padding(.top, 30)
                    
                    if isScoreType {
                        // Enhanced score display with added padding
                        VStack(spacing: 16) {
                            HStack(spacing: 12) {
                                Text("\(scoreValue)%")
                                    .font(.system(size: 36, weight: .bold))
                                    .foregroundColor(theme.color)
                                
                                Text(getScoreText(scoreValue))
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(theme.color.opacity(0.1))
                                    .cornerRadius(8)
                            }
                            .padding(.top, 10) // Added padding above the score
                            
                            // Enhanced centered progress bar (wider)
                            HStack {
                                Spacer()
                                VStack(spacing: 8) {
                                    GeometryReader { geometry in
                                        ZStack(alignment: .leading) {
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(Color.gray.opacity(0.15))
                                                .frame(height: 10)
                                            
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(theme.gradient)
                                                .frame(width: geometry.size.width * (Double(scoreValue) / 100.0), height: 10)
                                                .animation(.easeOut(duration: 1.2), value: true)
                                        }
                                    }
                                    .frame(width: 180, height: 10) // Made wider
                                    
                                    // Score range indicator
                                    HStack {
                                        Text("0%")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.gray)
                                        Spacer()
                                        Text("100%")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.gray)
                                    }
                                    .frame(width: 180) // Made wider
                                }
                                Spacer()
                            }
                        }
                    } else {
                        // Enhanced label display with added padding
                        VStack(spacing: 12) {
                            Text(labelValue)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                                .background(theme.gradient)
                                .cornerRadius(12)
                                .shadow(color: theme.color.opacity(0.3), radius: 8, x: 0, y: 4)
                        }
                        .padding(.top, 10) // Added padding above the label
                    }
                }
                .padding(.horizontal, 25)
                
                // Enhanced detailed insight section with better formatting
                VStack(alignment: .leading, spacing: 24) {
                    // Analysis section header
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(theme.color)
                        
                        Text("Detailed Analysis")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.black)
                        
                        Spacer()
                    }
                    .padding(.top, 30)
                    
                    // Main analysis text with better formatting
                    VStack(alignment: .leading, spacing: 12) {
                        Text(insight)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.black.opacity(0.85))
                            .lineLimit(nil)
                            .multilineTextAlignment(.leading)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 16)
                            .background(Color.white)
                            .cornerRadius(12)
                            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
                    }
                    
                    // Additional analysis details based on type with bullet points
                    if isScoreType {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("What This Means")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(theme.color)
                            
                            VStack(alignment: .leading, spacing: 12) {
                                ForEach(getEyebrowBulletPoints(for: title, score: scoreValue), id: \.self) { point in
                                    HStack(alignment: .top, spacing: 8) {
                                        Text("•")
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(theme.color)
                                            .padding(.top, 2)
                                        
                                        Text(point)
                                            .font(.system(size: 15, weight: .medium))
                                            .foregroundColor(.black.opacity(0.8))
                                            .lineLimit(nil)
                                            .multilineTextAlignment(.leading)
                                    }
                                }
                            }
                            .padding(.vertical, 12)
                            .padding(.horizontal, 16)
                            .background(Color.gray.opacity(0.05))
                            .cornerRadius(12)
                        }
                    }
                }
                .padding(.horizontal, 25)
                
                Spacer()
                
                // Enhanced close button (removed X icon)
                Button(action: {
                    dismiss()
                }) {
                    Text("Close")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(theme.gradient)
                        .cornerRadius(14)
                        .shadow(color: theme.color.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                .padding(.horizontal, 25)
                .padding(.bottom, 40) // Increased from 30 to 40 for more space
            }
            .background(Color(hex: "F8F9FA"))
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            // Removed the "Done" button from toolbar
        }
        .presentationDetents([.large]) // Changed from [.medium, .large] to only .large for taller popup
        .presentationDragIndicator(.visible)
    }
    
    // Helper function to provide bullet points for eyebrows
    private func getEyebrowBulletPoints(for title: String, score: Int) -> [String] {
        switch title {
        case "Brow Density":
            if score >= 85 {
                return [
                    "Your eyebrows have excellent thickness and fullness",
                    "Hair density is optimal for your facial structure",
                    "Continue your current grooming routine",
                    "Consider light trimming to maintain shape"
                ]
            } else if score >= 70 {
                return [
                    "Good eyebrow density with room for enhancement",
                    "Consider growth serums to increase thickness",
                    "Regular brushing can help distribute natural oils",
                    "Avoid over-plucking to preserve density"
                ]
            } else if score >= 55 {
                return [
                    "Moderate density that can be improved",
                    "Growth treatments may help increase thickness",
                    "Consider professional shaping consultation",
                    "Use nourishing oils to support hair health"
                ]
            } else {
                return [
                    "Lower density suggests need for growth support",
                    "Consider professional growth treatments",
                    "Avoid harsh hair removal methods",
                    "Consult with a brow specialist for best results"
                ]
            }
        case "Symmetry":
            if score >= 85 {
                return [
                    "Excellent symmetry between both eyebrows",
                    "Natural shape complements your facial features",
                    "Minimal maintenance needed to preserve balance",
                    "Regular light grooming will maintain this symmetry"
                ]
            } else if score >= 70 {
                return [
                    "Good symmetry with minor variations",
                    "Small adjustments could enhance balance",
                    "Professional shaping may help perfect symmetry",
                    "Focus on maintaining your natural arch"
                ]
            } else {
                return [
                    "Asymmetry can be corrected with proper shaping",
                    "Professional consultation recommended",
                    "Focus on growing out over-plucked areas",
                    "Use makeup to create temporary balance while growing"
                ]
            }
        case "Hair Health":
            if score >= 85 {
                return [
                    "Excellent eyebrow hair health and strength",
                    "Hair appears well-nourished and resilient",
                    "Continue current care routine",
                    "Regular conditioning will maintain this health"
                ]
            } else if score >= 70 {
                return [
                    "Good hair health with opportunity for improvement",
                    "Consider nourishing treatments for stronger hair",
                    "Gentle cleansing routine recommended",
                    "Avoid harsh chemicals or excessive manipulation"
                ]
            } else {
                return [
                    "Hair health could benefit from targeted care",
                    "Use gentle, nourishing products",
                    "Consider professional treatments",
                    "Avoid over-processing or harsh removal methods"
                ]
            }
        case "Arch Height":
            if score >= 85 {
                return [
                    "Perfect arch height for your facial structure",
                    "Natural arch enhances your eye shape",
                    "Minimal shaping needed to maintain definition",
                    "Your arch creates excellent facial balance"
                ]
            } else if score >= 70 {
                return [
                    "Good arch definition with enhancement potential",
                    "Small adjustments could improve the shape",
                    "Consider professional consultation for optimal arch",
                    "Your natural growth pattern supports good definition"
                ]
            } else {
                return [
                    "Arch definition could be enhanced",
                    "Professional shaping recommended",
                    "Focus on creating more defined peak",
                    "Regular maintenance will improve arch visibility"
                ]
            }
        case "Brow Length":
            return [
                "Length assessment helps determine optimal proportions",
                "Professional measurement can guide ideal length",
                "Balance with facial features is important",
                "Regular trimming maintains proper proportions"
            ]
        default:
            return [
                "This measurement helps assess eyebrow characteristics",
                "Professional consultation can provide detailed guidance",
                "Regular maintenance supports optimal appearance",
                "Individual features determine ideal measurements"
            ]
        }
    }
}
