import SwiftUI

struct BeardResultsView: View {
    @State private var animateProgress = false
    @StateObject private var analysisService = AnalysisService.shared
    
    // Beard-specific dark gradient theme
    private let theme: (gradient: LinearGradient, color: Color) = (
        gradient: LinearGradient(
            colors: [Color(hex: "2D3748"), Color(hex: "4A5568"), Color(hex: "718096")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        ),
        color: Color(hex: "2D3748")
    )
    
    private var results: [[String: Any]] {
        return analysisService.getBeardResults()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header Card
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Beard Analysis")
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
            
            // Grid of Beard Results
            ScrollView {
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 12) {
                    ForEach(0..<results.count, id: \.self) { index in
                        CompactBeardResultCard(
                            result: results[index],
                            theme: theme
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
        }
        .background(Color("F8F9FA"))
        .onAppear {
            // Refresh scan history to get latest data
            Task {
                await ScanHistoryService.shared.fetchScanHistory()
            }
            
            // Load stored beard analysis results
            analysisService.loadStoredBeardAnalysisResults()
            
            // Ensure we have the latest results
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                analysisService.loadStoredBeardAnalysisResults()
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                animateProgress = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("AnalysisCompleted"))) { _ in
            // Refresh the view when new analysis is completed
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                analysisService.loadStoredBeardAnalysisResults()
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

// Compact result card with beard-specific styling
struct CompactBeardResultCard: View {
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
                    
                    // Beard-specific gradient progress bar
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
            BeardDetailPopupView(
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

struct BeardResultsView_Previews: PreviewProvider {
    static var previews: some View {
        BeardResultsView()
    }
}

// Detail popup view for showing full beard analysis information
struct BeardDetailPopupView: View {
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
                                ForEach(getBeardBulletPoints(for: title, score: scoreValue), id: \.self) { point in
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
    
    // Helper function to provide bullet points for beards
    private func getBeardBulletPoints(for title: String, score: Int) -> [String] {
        switch title {
        case "Coverage":
            if score >= 85 {
                return [
                    "Excellent beard coverage across facial area",
                    "Full, even distribution of facial hair",
                    "Natural growth pattern supports great coverage",
                    "Minimal patches or thin areas detected"
                ]
            } else if score >= 70 {
                return [
                    "Good coverage with some areas for improvement",
                    "Most facial areas show healthy hair growth",
                    "Consider targeted treatments for sparse areas",
                    "Regular care can enhance overall coverage"
                ]
            } else if score >= 55 {
                return [
                    "Moderate coverage with room for enhancement",
                    "Some patchy areas may benefit from growth support",
                    "Consider beard growth oils or treatments",
                    "Professional consultation may help optimize growth"
                ]
            } else {
                return [
                    "Coverage suggests need for growth enhancement",
                    "Focus on promoting hair growth in sparse areas",
                    "Consider professional beard growth treatments",
                    "Patience and consistent care will improve coverage"
                ]
            }
        case "Density":
            if score >= 85 {
                return [
                    "Excellent beard density and thickness",
                    "Hair follicles are healthy and productive",
                    "Natural density creates full appearance",
                    "Maintain current care routine for best results"
                ]
            } else if score >= 70 {
                return [
                    "Good density with potential for enhancement",
                    "Consider supplements to support hair growth",
                    "Regular brushing can help distribute natural oils",
                    "Avoid harsh products that may damage hair"
                ]
            } else {
                return [
                    "Density could benefit from targeted support",
                    "Consider biotin or beard growth supplements",
                    "Use nourishing oils to support follicle health",
                    "Gentle care routine will help maximize growth"
                ]
            }
        case "Health":
            if score >= 85 {
                return [
                    "Excellent beard hair health and vitality",
                    "Hair appears strong, resilient, and well-nourished",
                    "Continue current care routine",
                    "Regular conditioning maintains optimal health"
                ]
            } else if score >= 70 {
                return [
                    "Good hair health with room for improvement",
                    "Consider deep conditioning treatments",
                    "Use gentle, nourishing beard products",
                    "Avoid excessive heat or harsh chemicals"
                ]
            } else {
                return [
                    "Hair health could benefit from enhanced care",
                    "Focus on moisturizing and nourishing treatments",
                    "Use high-quality beard oils and balms",
                    "Consider professional beard care consultation"
                ]
            }
        case "Mustache":
            if score >= 85 {
                return [
                    "Excellent mustache fullness and definition",
                    "Strong growth above the upper lip",
                    "Natural shape complements overall facial hair",
                    "Regular trimming will maintain excellent shape"
                ]
            } else if score >= 70 {
                return [
                    "Good mustache development with enhancement potential",
                    "Consider targeted growth treatments for fuller appearance",
                    "Regular styling can improve definition",
                    "Mustache wax may help shape and control"
                ]
            } else {
                return [
                    "Mustache area shows potential for improvement",
                    "Focus on promoting growth in upper lip area",
                    "Consider specialized mustache growth products",
                    "Patient care and styling will enhance appearance"
                ]
            }
        case "Growth Pattern":
            return [
                "Growth pattern assessment helps identify optimal styling",
                "Understanding natural growth direction aids in grooming",
                "Work with your natural pattern for best results",
                "Professional styling can maximize your growth pattern"
            ]
        case "Texture":
            return [
                "Texture analysis helps determine appropriate care products",
                "Different textures require specific grooming approaches",
                "Understanding your texture guides product selection",
                "Proper care enhances natural texture characteristics"
            ]
        default:
            return [
                "This measurement helps assess beard characteristics",
                "Professional consultation can provide detailed guidance",
                "Regular grooming supports optimal appearance",
                "Individual growth patterns determine ideal care approach"
            ]
        }
    }
}
