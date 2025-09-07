import SwiftUI

struct HairResultsView: View {
    @State private var animateProgress = false
    @StateObject private var analysisService = AnalysisService.shared
    
    // Hair-specific dark gradient theme
    private let theme: (gradient: LinearGradient, color: Color) = (
        gradient: LinearGradient(
            colors: [Color(hex: "1B4332"), Color(hex: "2D5A3D"), Color(hex: "40916C")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        ),
        color: Color(hex: "1B4332")
    )
    
    private var results: [[String: Any]] {
        return analysisService.getHairResults()
    }
    
    @State private var showOverallAnalysisPopup = false
    @State private var showAssetManagement = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header Card
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Hair Analysis")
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
                    
                    // Training Button
                    Button(action: {
                        showAssetManagement = true
                    }) {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(theme.color)
                            .padding(8)
                            .background(Color.gray.opacity(0.1))
                            .clipShape(Circle())
                    }
                    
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
            .onTapGesture {
                showOverallAnalysisPopup = true
            }
            .sheet(isPresented: $showOverallAnalysisPopup) {
                OverallAnalysisPopupView(results: results, theme: theme)
            }
            .sheet(isPresented: $showAssetManagement) {
                AssetManagementView()
            }
            
            // Grid of Hair Results
            ScrollView {
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 12) {
                    ForEach(0..<results.count, id: \.self) { index in
                        CompactHairResultCard(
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
            
            // Load stored analysis results
            analysisService.loadStoredAnalysisResults()
            
            // Ensure we have the latest results
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                analysisService.loadStoredAnalysisResults()
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation { animateProgress = true }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("AnalysisCompleted"))) { _ in
            // Refresh the view when new analysis is completed
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                analysisService.loadStoredAnalysisResults()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation { animateProgress = true }
            }
        }
        .onChange(of: analysisService.isAnalysisComplete) { _ in
            // Re-animate when analysis is complete
            animateProgress = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                animateProgress = true
            }
        }
    }
    
    private var scoreValue: Int {
        let scores = results.compactMap { result -> Int? in
            if result["type"] as? String == "score" {
                let title = result["title"] as? String ?? ""
                // Exclude hairline recession and crown thinning from overall score since they use inverse scoring
                if title == "Hairline Recession" || title == "Crown Thinning" {
                    return nil
                }
                return result["value"] as? Int
            }
            return nil
        }
        return scores.isEmpty ? 0 : scores.reduce(0, +) / scores.count
    }
    
    private var scoreText: String {
        let score = scoreValue
        switch score {
        case 0..<25:
            return "Poor"
        case 25..<50:
            return "Fair"
        case 50..<70:
            return "Good"
        case 70..<85:
            return "Very Good"
        default:
            return "Excellent"
        }
    }
}

// Compact result card with hair-specific styling
struct CompactHairResultCard: View {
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
        // Special handling for hairline recession and crown thinning (lower is better)
        if title == "Hairline Recession" || title == "Crown Thinning" {
            if score <= 5 { return "Excellent" }
            else if score <= 15 { return "Great" }
            else if score <= 30 { return "Good" }
            else if score <= 50 { return "Fair" }
            else { return "Poor" }
        }
        
        // Standard scoring for other categories (higher is better)
        if score >= 85 { return "Excellent" }
        else if score >= 70 { return "Great" }
        else if score >= 55 { return "Good" }
        else if score >= 40 { return "Fair" }
        else { return "Poor" }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Consistent header with uniform styling
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.black)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            if isScoreType {
                // Consistent score-based layout
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .bottom, spacing: 4) {
                        Text("\(scoreValue)%")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(theme.color)
                        
                        Text(getScoreText(scoreValue))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.black)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    // Consistent progress bar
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
                    
                    // Add short insight text
                    Text(insight)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(theme.color.opacity(0.8))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            } else {
                // Consistent label-based layout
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
                    
                    // Add short insight text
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
        .frame(minHeight: 120, maxHeight: 120) // Increased height from 100 to 120 to utilize extra white space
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
            DetailPopupView(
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

struct HairResultsView_Previews: PreviewProvider {
    static var previews: some View {
        HairResultsView()
    }
}

// Detail popup view for showing full analysis information
struct DetailPopupView: View {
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
                                ForEach(getBulletPoints(for: title, score: scoreValue), id: \.self) { point in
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
    
    // Helper function to provide bullet points
    private func getBulletPoints(for title: String, score: Int) -> [String] {
        switch title {
        case "Hair Health":
            if score >= 80 {
                return [
                    "Your hair shows excellent shine and minimal damage",
                    "Continue with your current hair care routine",
                    "Consider regular trims to maintain this condition",
                    "Use quality products to preserve hair health"
                ]
            } else if score >= 60 {
                return [
                    "Your hair is in good condition overall",
                    "Consider adding more moisturizing products",
                    "Reduce heat styling to prevent damage",
                    "Use a weekly deep conditioning treatment"
                ]
            } else {
                return [
                    "Your hair may need extra attention and care",
                    "Consider consulting with a hair care professional",
                    "Use gentle, nourishing hair products",
                    "Avoid harsh chemicals and excessive heat"
                ]
            }
        case "Hair Density":
            if score >= 80 {
                return [
                    "You have excellent hair density with thick coverage",
                    "Your hair appears full and voluminous",
                    "Consider volumizing products for added fullness",
                    "Regular scalp massages can maintain density"
                ]
            } else if score >= 60 {
                return [
                    "Your hair density is good with moderate coverage",
                    "Consider volumizing products for added fullness",
                    "Gentle brushing can help distribute natural oils",
                    "Avoid tight hairstyles that may cause tension"
                ]
            } else {
                return [
                    "Your hair density is lower than average",
                    "Consider consulting with a hair restoration specialist",
                    "Use gentle hair care practices",
                    "Consider scalp treatments to promote growth"
                ]
            }
        case "Hairline Recession":
            if score <= 20 {
                return [
                    "Your hairline shows minimal recession",
                    "This is normal and indicates good hairline health",
                    "Continue with your current hair care routine",
                    "Monitor for any changes over time"
                ]
            } else if score <= 40 {
                return [
                    "You have some hairline recession",
                    "Consider early intervention strategies",
                    "Use gentle hair care practices",
                    "Consult with a specialist for preventive measures"
                ]
            } else {
                return [
                    "Your hairline shows significant recession",
                    "Consider consulting with a hair restoration specialist",
                    "Early intervention can improve outcomes",
                    "Explore medical and non-medical treatment options"
                ]
            }
        case "Crown Thinning":
            if score <= 20 {
                return [
                    "Your crown area shows minimal thinning",
                    "This indicates good overall hair health",
                    "Continue with your current hair care routine",
                    "Regular scalp care can maintain crown density"
                ]
            } else if score <= 40 {
                return [
                    "You have some crown thinning",
                    "Consider preventive measures to maintain density",
                    "Use gentle hair care practices",
                    "Consider scalp treatments and monitoring"
                ]
            } else {
                return [
                    "Your crown shows significant thinning",
                    "Consider consulting with a hair restoration specialist",
                    "Early intervention can improve outcomes",
                    "Explore both medical and non-medical options"
                ]
            }
        case "Hair Thickness":
            if score >= 80 {
                return [
                    "Your individual hair strands are thick and strong",
                    "This contributes to overall hair volume and health",
                    "Use protein treatments to maintain strength",
                    "Avoid over-processing that can weaken strands"
                ]
            } else if score >= 60 {
                return [
                    "Your hair thickness is good",
                    "Consider protein treatments to strengthen strands",
                    "Use gentle hair care practices",
                    "Avoid harsh chemicals that can damage hair"
                ]
            } else {
                return [
                    "Your hair strands are thinner than average",
                    "Consider strengthening treatments and consultations",
                    "Use gentle, nourishing hair products",
                    "Avoid excessive heat and chemical treatments"
                ]
            }
        case "Scalp Condition":
            if score >= 80 {
                return [
                    "Your scalp appears healthy with no visible issues",
                    "Continue with your current scalp care routine",
                    "Regular gentle cleansing maintains scalp health",
                    "Monitor for any changes or concerns"
                ]
            } else if score >= 60 {
                return [
                    "Your scalp is in good condition",
                    "Consider additional care and attention",
                    "Use gentle scalp care products",
                    "Regular scalp massages can improve circulation"
                ]
            } else {
                return [
                    "Your scalp may need attention",
                    "Consider consulting with a dermatologist",
                    "Use gentle, non-irritating scalp products",
                    "Monitor for any persistent issues"
                ]
            }
        default:
            return [
                "This metric provides important insights into your hair characteristics",
                "Understanding these results helps guide your hair care routine",
                "Consider consulting with professionals for personalized advice",
                "Regular monitoring can help track improvements over time"
            ]
        }
    }
}

// Overall analysis popup view for showing comprehensive breakdown
struct OverallAnalysisPopupView: View {
    let results: [[String: Any]]
    let theme: (gradient: LinearGradient, color: Color)
    
    @Environment(\.dismiss) private var dismiss
    
    private var overallScore: Int {
        let scores = results.compactMap { result -> Int? in
            if result["type"] as? String == "score" {
                return result["value"] as? Int
            }
            return nil
        }
        return scores.isEmpty ? 0 : scores.reduce(0, +) / scores.count
    }
    
    private func getScoreText(_ score: Int) -> String {
        if score >= 85 { return "Excellent" }
        else if score >= 70 { return "Great" }
        else if score >= 55 { return "Good" }
        else if score >= 40 { return "Fair" }
        else { return "Poor" }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 20) {
                    Text("Overall Hair Analysis")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                        .padding(.top, 30)
                    
                    // Overall score display
                    VStack(spacing: 16) {
                        HStack(spacing: 12) {
                            Text("\(overallScore)%")
                                .font(.system(size: 36, weight: .bold))
                                .foregroundColor(theme.color)
                            
                            Text(getScoreText(overallScore))
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(theme.color.opacity(0.1))
                                .cornerRadius(8)
                        }
                        
                        // Overall progress bar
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
                                            .frame(width: geometry.size.width * (Double(overallScore) / 100.0), height: 10)
                                            .animation(.easeOut(duration: 1.2), value: true)
                                    }
                                }
                                .frame(width: 180, height: 10)
                                
                                HStack {
                                    Text("0%")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.gray)
                                    Spacer()
                                    Text("100%")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.gray)
                                }
                                .frame(width: 180)
                            }
                            Spacer()
                        }
                    }
                }
                .padding(.horizontal, 25)
                
                // Parameter breakdown
                VStack(alignment: .leading, spacing: 24) {
                    // Section header
                    HStack {
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(theme.color)
                        
                        Text("Parameter Breakdown")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.black)
                        
                        Spacer()
                    }
                    .padding(.top, 30)
                    
                    // Individual parameters
                    VStack(spacing: 16) {
                        ForEach(0..<results.count, id: \.self) { index in
                            let result = results[index]
                            let title = result["title"] as? String ?? ""
                            let isScoreType = result["type"] as? String == "score"
                            let scoreValue = result["value"] as? Int ?? 0
                            let labelValue = result["valueLabel"] as? String ?? ""
                            let insight = result["insight"] as? String ?? ""
                            
                            ParameterBreakdownRow(
                                title: title,
                                isScoreType: isScoreType,
                                scoreValue: scoreValue,
                                labelValue: labelValue,
                                insight: insight,
                                theme: theme
                            )
                        }
                    }
                }
                .padding(.horizontal, 25)
                
                Spacer()
                
                // Close button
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
                .padding(.bottom, 30)
            }
            .background(Color(hex: "F8F9FA"))
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

// Parameter breakdown row component
struct ParameterBreakdownRow: View {
    let title: String
    let isScoreType: Bool
    let scoreValue: Int
    let labelValue: String
    let insight: String
    let theme: (gradient: LinearGradient, color: Color)
    
    private func getScoreText(_ score: Int) -> String {
        if score >= 85 { return "Excellent" }
        else if score >= 70 { return "Great" }
        else if score >= 55 { return "Good" }
        else if score >= 40 { return "Fair" }
        else { return "Poor" }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
                
                Spacer()
                
                if isScoreType {
                    Text("\(scoreValue)%")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(theme.color)
                } else {
                    Text(labelValue)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(theme.gradient)
                        .cornerRadius(6)
                }
            }
            
            if isScoreType {
                // Mini progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.gray.opacity(0.1))
                            .frame(height: 4)
                        
                        RoundedRectangle(cornerRadius: 2)
                            .fill(theme.gradient)
                            .frame(width: geometry.size.width * (Double(scoreValue) / 100.0), height: 4)
                    }
                }
                .frame(height: 4)
                
                Text(getScoreText(scoreValue))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.gray)
            }
            
            Text(insight)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.black.opacity(0.7))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(8)
        .shadow(color: Color.black.opacity(0.03), radius: 2, x: 0, y: 1)
    }
} 
