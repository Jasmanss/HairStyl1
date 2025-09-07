import SwiftUI

struct AssetTestView: View {
    @StateObject private var assetTrainingService = AssetBasedTrainingService.shared
    @State private var testResults: [String: Bool] = [:]
    @State private var isTesting = false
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
                        Text("Asset Training Test")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                        
                        Text("Verify that all training assets are properly loaded")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20)
                    
                    // Test Button
                    Button(action: {
                        testAllAssets()
                    }) {
                        HStack {
                            if isTesting {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "checkmark.shield")
                                    .font(.system(size: 18))
                            }
                            
                            Text(isTesting ? "Testing..." : "Test All Assets")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(theme.gradient)
                        .cornerRadius(12)
                        .shadow(color: theme.color.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                    .disabled(isTesting)
                    .padding(.horizontal, 16)
                    
                    // Test Results
                    if !testResults.isEmpty {
                        VStack(spacing: 16) {
                            HStack {
                                Image(systemName: "list.bullet")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(theme.color)
                                
                                Text("Test Results")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.black)
                                
                                Spacer()
                            }
                            
                            VStack(spacing: 12) {
                                ForEach(Array(testResults.keys.sorted()), id: \.self) { assetName in
                                    HStack {
                                        Text(assetName)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.black)
                                        
                                        Spacer()
                                        
                                        if testResults[assetName] == true {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 16))
                                                .foregroundColor(.green)
                                        } else {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.system(size: 16))
                                                .foregroundColor(.red)
                                        }
                                    }
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 12)
                                    .background(testResults[assetName] == true ? Color.green.opacity(0.05) : Color.red.opacity(0.05))
                                    .cornerRadius(8)
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
                        .padding(.horizontal, 16)
                    }
                    
                    // Summary
                    if !testResults.isEmpty {
                        VStack(spacing: 16) {
                            HStack {
                                Image(systemName: "chart.bar.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(theme.color)
                                
                                Text("Summary")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.black)
                                
                                Spacer()
                            }
                            
                            let passed = testResults.values.filter { $0 }.count
                            let total = testResults.count
                            
                            VStack(spacing: 12) {
                                HStack {
                                    Text("Assets Loaded")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.black)
                                    
                                    Spacer()
                                    
                                    Text("\(passed)/\(total)")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(passed == total ? .green : .orange)
                                }
                                
                                if passed == total {
                                    HStack {
                                        Image(systemName: "checkmark.shield")
                                            .font(.system(size: 14))
                                            .foregroundColor(.green)
                                        
                                        Text("All assets are properly loaded and ready for AI training")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.green)
                                        
                                        Spacer()
                                    }
                                } else {
                                    HStack {
                                        Image(systemName: "exclamationmark.triangle")
                                            .font(.system(size: 14))
                                            .foregroundColor(.orange)
                                        
                                        Text("Some assets are missing. Please add the missing images to your assets.")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.orange)
                                        
                                        Spacer()
                                    }
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
                        .padding(.horizontal, 16)
                    }
                }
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
    
    private func testAllAssets() {
        isTesting = true
        testResults.removeAll()
        
        // Get all training assets
        let allAssets = assetTrainingService.getAllTrainingAssets()
        
        // Test each asset
        for asset in allAssets {
            let isLoaded = assetTrainingService.getAssetImage(named: asset.assetName) != nil
            testResults[asset.assetName] = isLoaded
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isTesting = false
        }
    }
}

struct AssetTestView_Previews: PreviewProvider {
    static var previews: some View {
        AssetTestView()
    }
} 