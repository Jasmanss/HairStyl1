import SwiftUI

struct AssetManagementView: View {
    @StateObject private var assetTrainingService = AssetBasedTrainingService.shared
    @StateObject private var analysisService = AnalysisService.shared
    @State private var showingAssetValidation = false
    @State private var showingAssetTest = false
    @Environment(\.dismiss) private var dismiss
    
    // Hair-specific dark gradient theme
    private let theme: (gradient: LinearGradient, color: Color) = (
        gradient: LinearGradient(
            colors: [Color(hex: "1B4332"), Color(hex: "2D5A3D"), Color(hex: "40916C")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        ),
        color: Color(hex: "1B4332")
    )
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 16) {
                        Text("Asset Training Management")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                        
                        Text("Manage reference images for AI training")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20)
                    
                    // Asset Status Card
                    AssetStatusCard(assetTrainingService: assetTrainingService, theme: theme)
                    
                    // Training Mode Toggle
                    TrainingModeCard(analysisService: analysisService, theme: theme)
                    
                    // Asset Categories
                    AssetCategoriesSection(assetTrainingService: assetTrainingService, theme: theme)
                    
                    // Missing Assets
                    MissingAssetsSection(assetTrainingService: assetTrainingService, theme: theme)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .background(Color(hex: "F8F9FA"))
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Back") {
                        dismiss()
                    }
                    .foregroundColor(theme.color)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        Button(action: {
                            showingAssetTest = true
                        }) {
                            Image(systemName: "checkmark.shield")
                                .foregroundColor(theme.color)
                        }
                        
                        Button(action: {
                            showingAssetValidation = true
                        }) {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundColor(theme.color)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showingAssetValidation) {
            AssetValidationView(assetTrainingService: assetTrainingService, theme: theme)
        }
        .sheet(isPresented: $showingAssetTest) {
            AssetTestView()
        }
    }
}

// MARK: - Asset Status Card
struct AssetStatusCard: View {
    @ObservedObject var assetTrainingService: AssetBasedTrainingService
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "photo.stack")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(theme.color)
                
                Text("Asset Status")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)
                
                Spacer()
            }
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                AssetStatCard(
                    title: "Total Assets",
                    value: "\(assetTrainingService.getAllTrainingAssets().count)",
                    icon: "photo.stack",
                    theme: theme
                )
                
                AssetStatCard(
                    title: "Available",
                    value: "\(assetTrainingService.getAvailableAssets().count)",
                    icon: "checkmark.circle",
                    theme: theme
                )
                
                AssetStatCard(
                    title: "Missing",
                    value: "\(assetTrainingService.validateAssets().count)",
                    icon: "exclamationmark.triangle",
                    theme: theme
                )
                
                AssetStatCard(
                    title: "Categories",
                    value: "\(assetTrainingService.getTrainingStats().filter { $0.value > 0 }.count)",
                    icon: "folder.fill",
                    theme: theme
                )
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

struct AssetStatCard: View {
    let title: String
    let value: String
    let icon: String
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(theme.color)
            
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.black)
            
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }
}

// MARK: - Training Mode Card
struct TrainingModeCard: View {
    @ObservedObject var analysisService: AnalysisService
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(theme.color)
                
                Text("Training Mode")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)
                
                Spacer()
            }
            
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(analysisService.useAssetTraining ? "Asset Training" : "Standard Analysis")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.black)
                        
                        Text(analysisService.useAssetTraining ? "Using reference images for enhanced accuracy" : "Using OpenAI's general knowledge")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(.gray)
                    }
                    
                    Spacer()
                    
                    Toggle("", isOn: $analysisService.useAssetTraining)
                        .toggleStyle(SwitchToggleStyle(tint: theme.color))
                }
                
                if analysisService.useAssetTraining {
                    HStack {
                        Image(systemName: "info.circle")
                            .font(.system(size: 14))
                            .foregroundColor(.blue)
                        
                        Text("Asset training provides more accurate results by comparing to reference images")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.blue)
                        
                        Spacer()
                    }
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Asset Categories Section
struct AssetCategoriesSection: View {
    @ObservedObject var assetTrainingService: AssetBasedTrainingService
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "folder.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(theme.color)
                
                Text("Asset Categories")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)
                
                Spacer()
            }
            
            VStack(spacing: 12) {
                ForEach(HairCategory.allCases, id: \.self) { category in
                    let assets = assetTrainingService.getTrainingAssets(for: category)
                    let availableAssets = assets.filter { assetTrainingService.getAssetImage(named: $0.assetName) != nil }
                    
                    CategoryAssetRow(
                        category: category,
                        totalAssets: assets.count,
                        availableAssets: availableAssets.count,
                        theme: theme
                    )
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

struct CategoryAssetRow: View {
    let category: HairCategory
    let totalAssets: Int
    let availableAssets: Int
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(category.rawValue)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
                
                Text("\(availableAssets)/\(totalAssets) assets available")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(availableAssets == totalAssets ? .green : .orange)
            }
            
            Spacer()
            
            if availableAssets == totalAssets {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.green)
            } else {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.orange)
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Missing Assets Section
struct MissingAssetsSection: View {
    @ObservedObject var assetTrainingService: AssetBasedTrainingService
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.orange)
                
                Text("Missing Assets")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)
                
                Spacer()
            }
            
            let missingAssets = assetTrainingService.validateAssets()
            
            if missingAssets.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.shield")
                        .font(.system(size: 32))
                        .foregroundColor(.green)
                    
                    Text("All Assets Available")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.green)
                    
                    Text("All training assets are properly configured")
                        .font(.system(size: 14, weight: .regular))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 20)
            } else {
                VStack(spacing: 12) {
                    ForEach(missingAssets, id: \.self) { assetName in
                        HStack {
                            Image(systemName: "photo")
                                .font(.system(size: 14))
                                .foregroundColor(.orange)
                            
                            Text(assetName)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.black)
                            
                            Spacer()
                            
                            Text("Missing")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.orange)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.orange.opacity(0.1))
                                .cornerRadius(4)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Asset Validation View
struct AssetValidationView: View {
    @ObservedObject var assetTrainingService: AssetBasedTrainingService
    let theme: (gradient: LinearGradient, color: Color)
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    Text("Asset Validation")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                        .padding(.top, 30)
                    
                    // Validation Results
                    VStack(spacing: 16) {
                        HStack {
                            Image(systemName: "checkmark.shield")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(theme.color)
                            
                            Text("Validation Results")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.black)
                            
                            Spacer()
                        }
                        
                        let missingAssets = assetTrainingService.validateAssets()
                        let availableAssets = assetTrainingService.getAvailableAssets()
                        
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 16) {
                            AssetValidationStatCard(
                                title: "Available",
                                value: "\(availableAssets.count)",
                                icon: "checkmark.circle",
                                color: .green,
                                theme: theme
                            )
                            
                            AssetValidationStatCard(
                                title: "Missing",
                                value: "\(missingAssets.count)",
                                icon: "exclamationmark.triangle",
                                color: .orange,
                                theme: theme
                            )
                        }
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
                    
                    // Missing Assets List
                    if !assetTrainingService.validateAssets().isEmpty {
                        VStack(spacing: 16) {
                            HStack {
                                Image(systemName: "exclamationmark.triangle")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.orange)
                                
                                Text("Missing Assets")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.black)
                                
                                Spacer()
                            }
                            
                            VStack(spacing: 8) {
                                ForEach(assetTrainingService.validateAssets(), id: \.self) { assetName in
                                    HStack {
                                        Text(assetName)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.black)
                                        
                                        Spacer()
                                        
                                        Text("Add to Assets")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.orange)
                                    }
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 12)
                                    .background(Color.orange.opacity(0.05))
                                    .cornerRadius(8)
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .background(Color(hex: "F8F9FA"))
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(theme.color)
                }
            }
        }
    }
}

struct AssetValidationStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(color)
            
            Text(value)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.black)
            
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }
}

struct AssetManagementView_Previews: PreviewProvider {
    static var previews: some View {
        AssetManagementView()
    }
} 