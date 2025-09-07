import SwiftUI

struct ResultsView: View {
    @State private var selectedResultsCategory = 0
    @State private var categories: [String] = ["Hair", "Eyebrows", "Beard", "Insight"]
    @StateObject private var userDataManager = UserDataManager.shared
    
    var body: some View {
        VStack(spacing: 0) {
            // Category Tab Bar
            HStack {
                ForEach(0..<categories.count, id: \.self) { index in
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                            selectedResultsCategory = index
                        }
                    }) {
                        VStack(spacing: 8) {
                            Text(categories[index])
                                .font(.system(size: 16, weight: selectedResultsCategory == index ? .semibold : .medium))
                                .foregroundColor(.black)
                                .multilineTextAlignment(.center)
                            
                            Rectangle()
                                .fill(selectedResultsCategory == index ? Color.black : Color.clear)
                                .frame(width: 32, height: 2)
                                .cornerRadius(1)
                                .transition(.scale)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.white)
            
            Divider().opacity(0.1)
            
            // Page Switching
            TabView(selection: $selectedResultsCategory) {
                HairResultsView().tag(0)
                EyebrowResultsView().tag(1)
                if shouldShowBeardCategory {
                    BeardResultsView().tag(2)
                }
                AIInsightsView().tag(shouldShowBeardCategory ? 3 : 2)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
        }
        .background(Color("F8F9FA"))
        .onAppear {
            loadUserData()
        }
        .onChange(of: userDataManager.userData) { _ in
            updateCategories()
        }
    }
    
    private var shouldShowBeardCategory: Bool {
        guard let userData = userDataManager.userData else { return true }
        return userData.gender?.lowercased() == "male" && (userData.hasFacialHair ?? false)
    }
    
    private func loadUserData() {
        // Load user data from the global manager
        if userDataManager.userData != nil {
            updateCategories()
        } else {
            // Load data if not already loaded
            if !userDataManager.isLoaded {
                Task {
                    await userDataManager.loadUserData()
                }
            }
        }
    }
    
    private func updateCategories() {
        if !shouldShowBeardCategory {
            self.categories = ["Hair", "Eyebrows", "Insight"]
            // Reset selection if it's out of bounds
            if selectedResultsCategory >= categories.count {
                selectedResultsCategory = 0
            }
        } else {
            self.categories = ["Hair", "Eyebrows", "Beard", "Insight"]
        }
    }
} 
