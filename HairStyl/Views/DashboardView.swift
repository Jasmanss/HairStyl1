import SwiftUI

struct DashboardView: View {
    @State private var selectedTab = 0
    @State private var showingScanSheet = false
    @State private var showingSignOutLoader = false
    @State private var showLoginView = false
    @State private var showingAppGuide = false
    @State private var isDeletingAccount = false
    
    // Empty data - no sample data
    let previousScans: [[String: String]] = []
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                VStack(spacing: 0) {
                    // Safe area spacer
                    Spacer()                    
                    // App header with HAIRSTYL title
                    ZStack {
                        Rectangle()
                            .fill(Color.white)
                            .frame(height: 60)
                        
                        Text("HAIRSTYL")
                            .font(.custom("LOT", size: 22))
                            .kerning(2)
                            .foregroundColor(.black)
                        
                        HStack {
                            Spacer()
                            
                            Button(action: {
                                showingAppGuide = true
                            }) {
                                Image(systemName: "questionmark.circle")
                                    .font(.system(size: 20))
                                    .foregroundColor(.black)
                            }
                            .padding(.trailing, 20)
                        }
                    }
                    .padding(.top, 50) // Added 50 points of padding to shift everything down
                    
                    // Main content area
                    ZStack {
                        // Background
                        Color.white
                        
                        // Tab content
                        VStack {
                            if selectedTab == 0 {
                                ResultsView()
                                    .padding(.top, -5) // Reduced padding to bring content closer to title
                            } else if selectedTab == 1 {
                                RoutineView()
                                    .padding(.top, -5) // Reduced padding to bring content closer to title
                            } else if selectedTab == 2 {
                                HistoryView()
                                    .padding(.top, -5) // Reduced padding to bring content closer to title
                            } else if selectedTab == 3 {
                                SettingsView(onSignOut: {
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        showingSignOutLoader = true
                                    }
                                    
                                    // Simulate sign out process with delay
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                        // Clear user data, tokens, etc.
                                        clearUserData()
                                        
                                        withAnimation(.easeInOut(duration: 0.3)) {
                                            showingSignOutLoader = false
                                            showLoginView = true
                                        }
                                    }
                                }, onDeleteAccount: {
                                    isDeletingAccount = true
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        showingSignOutLoader = true
                                    }
                                    
                                    // Simulate delete account process with delay
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                        // Clear user data, tokens, etc.
                                        clearUserData()
                                        
                                        withAnimation(.easeInOut(duration: 0.3)) {
                                            showingSignOutLoader = false
                                            isDeletingAccount = false
                                            showLoginView = true
                                        }
                                    }
                                })
                                .padding(.top, -5) // Reduced padding to bring content closer to title
                            }
                        }
                        .padding(.top, 5) // Reduced overall padding to bring content closer to title
                    }
                    
                    Spacer() // Push tab bar to bottom
                    
                    // Tab bar with proper bottom padding
                    ZStack {
                        Rectangle()
                            .fill(Color.white)
                            .frame(height: 70 + (geometry.safeAreaInsets.bottom > 0 ? geometry.safeAreaInsets.bottom : 20))
                            .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: -5)
                        
                        VStack(spacing: 0) {
                            HStack {
                                TabButton(iconName: "house.fill", title: "Home", isSelected: selectedTab == 0) {
                                    selectedTab = 0
                                }
                                
                                TabButton(iconName: "list.bullet.clipboard", title: "Routine", isSelected: selectedTab == 1) {
                                    selectedTab = 1
                                }
                                
                                Spacer()
                                    .frame(width: 70)
                                
                                TabButton(iconName: "clock.arrow.circlepath", title: "History", isSelected: selectedTab == 2) {
                                    selectedTab = 2
                                }
                                
                                TabButton(iconName: "gearshape.fill", title: "Settings", isSelected: selectedTab == 3) {
                                    selectedTab = 3
                                }
                            }
                            .padding(.top, 10)
                            
                            // Bottom safe area spacer
                            Spacer()
                                .frame(height: geometry.safeAreaInsets.bottom > 0 ? geometry.safeAreaInsets.bottom + 10 : 30)
                        }
                    }
                }
                .background(Color.white)
                
                // Floating scan button with adjusted position
                VStack {
                    Spacer()
                    
                    Button(action: {
                        showingScanSheet = true
                    }) {
                        ZStack {
                            Circle()
                                .fill(Color.black)
                                .frame(width: 70, height: 70)
                                .shadow(color: Color.black.opacity(0.3), radius: 5, x: 0, y: 3)
                            
                            Image(systemName: "camera.fill")
                                .font(.system(size: 28))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.bottom, 35 + (geometry.safeAreaInsets.bottom > 0 ? geometry.safeAreaInsets.bottom : 20))
                }
            }
            .edgesIgnoringSafeArea(.all)
        }
        .sheet(isPresented: $showingScanSheet) {
            ScannerView(isPresented: $showingScanSheet)
        }
        .fullScreenCover(isPresented: $showLoginView) {
            LoginView()
        }
        .overlay(
            // App Guide Overlay
            Group {
                if showingAppGuide {
                    AppGuideOverlay(isPresented: $showingAppGuide)
                }
            }
        )
        .overlay(
            // Full screen sign out overlay
            Group {
                if showingSignOutLoader {
                    ZStack {
                        Color.black.opacity(0.6)
                            .ignoresSafeArea(.all)
                        
                        VStack(spacing: 20) {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(1.5)
                            
                            Text(isDeletingAccount ? "Deleting account..." : "Signing out...")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundColor(.white)
                        }
                        .padding(40)
                        .background(Color.black.opacity(0.8))
                        .cornerRadius(20)
                    }
                    .transition(.opacity)
                    .zIndex(1000) // Ensure it's on top of everything
                }
            }
        )
    }
    
    private func clearUserData() {
        // Clear UserDefaults, Keychain, Core Data, etc.
        UserDefaults.standard.removeObject(forKey: "isLoggedIn")
        UserDefaults.standard.removeObject(forKey: "userToken")
        UserDefaults.standard.removeObject(forKey: "userData")
        UserDefaults.standard.removeObject(forKey: "userFirstName")
        UserDefaults.standard.removeObject(forKey: "userAge")
        UserDefaults.standard.removeObject(forKey: "userGender")
        UserDefaults.standard.removeObject(forKey: "userSignInMethod")
        // Add any other cleanup logic here
    }
}

struct AppGuideOverlay: View {
    @Binding var isPresented: Bool
    @State private var currentPage = 0
    
    let guidePages = [
        GuidePageData(
            title: "Welcome to HAIRSTYL",
            subtitle: "Your AI-Powered Hair Care Companion",
            description: "Get personalized recommendations for your hair, eyebrows, and beard using advanced AI technology.",
            icon: "sparkles",
            accentColor: .blue
        ),
        GuidePageData(
            title: "Scan Your Hair",
            subtitle: "AI Analysis in Seconds",
            description: "Take photos of your hair from different angles. Our AI analyzes texture, thickness, and health to create your profile.",
            icon: "camera.fill",
            accentColor: .green
        ),
        GuidePageData(
            title: "Hair Care Solutions",
            subtitle: "Personalized Recommendations",
            description: "Get custom routines for hair growth, styling, maintenance, and treating specific concerns like recession or thinning.",
            icon: "leaf.fill",
            accentColor: .orange
        ),
        GuidePageData(
            title: "Eyebrow & Beard Care",
            subtitle: "Complete Grooming Guide",
            description: "Receive tailored advice for eyebrow shaping, beard growth, maintenance, and styling based on your facial features.",
            icon: "person.fill",
            accentColor: .purple
        ),
        GuidePageData(
            title: "Track Your Progress",
            subtitle: "See Your Transformation",
            description: "Monitor your hair journey with progress photos, routine tracking, and personalized insights to achieve your goals.",
            icon: "chart.line.uptrend.xyaxis",
            accentColor: .red
        )
    ]
    
    var body: some View {
        ZStack {
            // Background overlay
            Color.black.opacity(0.6)
                .ignoresSafeArea(.all)
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        isPresented = false
                    }
                }
            
            // Guide card
            VStack(spacing: 0) {
                // Card content
                TabView(selection: $currentPage) {
                    ForEach(0..<guidePages.count, id: \.self) { index in
                        GuidePageView(page: guidePages[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Custom page indicator and controls
                VStack(spacing: 20) {
                    // Page dots
                    HStack(spacing: 8) {
                        ForEach(0..<guidePages.count, id: \.self) { index in
                            Circle()
                                .fill(currentPage == index ? Color.black : Color.gray.opacity(0.3))
                                .frame(width: 8, height: 8)
                                .animation(.easeInOut(duration: 0.2), value: currentPage)
                        }
                    }
                    
                    // Navigation buttons
                    HStack {
                        if currentPage > 0 {
                            Button("Previous") {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    currentPage -= 1
                                }
                            }
                            .foregroundColor(.gray)
                        } else {
                            Spacer()
                        }
                        
                        Spacer()
                        
                        if currentPage < guidePages.count - 1 {
                            Button("Next") {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    currentPage += 1
                                }
                            }
                            .foregroundColor(.black)
                            .fontWeight(.semibold)
                        } else {
                            Button("Get Started") {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    isPresented = false
                                }
                            }
                            .foregroundColor(.white)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(Color.black)
                            .cornerRadius(20)
                        }
                    }
                    .padding(.horizontal, 30)
                }
                .padding(.bottom, 30)
            }
            .frame(
                width: UIScreen.main.bounds.width * 0.8,
                height: UIScreen.main.bounds.height * 0.55
            )
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)
        }
        .transition(.opacity)
        .zIndex(1001)
    }
}

struct GuidePageView: View {
    let page: GuidePageData
    
    var body: some View {
        VStack(spacing: 25) {
            Spacer()
            
            // Icon
            Image(systemName: page.icon)
                .font(.system(size: 50))
                .foregroundColor(page.accentColor)
                .padding(.bottom, 10)
            
            // Title
            Text(page.title)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
            
            // Subtitle
            Text(page.subtitle)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(page.accentColor)
                .multilineTextAlignment(.center)
            
            // Description
            Text(page.description)
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .padding(.horizontal, 20)
            
            Spacer()
        }
        .padding(20)
    }
}

struct GuidePageData {
    let title: String
    let subtitle: String
    let description: String
    let icon: String
    let accentColor: Color
}
