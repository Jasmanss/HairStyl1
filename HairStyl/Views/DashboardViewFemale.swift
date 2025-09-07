import SwiftUI

struct DashboardViewFemale: View {
    @State private var selectedTab = 0
    @State private var showingScanSheet = false
    
    // Empty data - no sample data
    let previousScans: [[String: String]] = []
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // App header
                ZStack {
                    Rectangle()
                        .fill(Color.white)
                        .frame(height: 60)
                    
                    Text("HAIRSTYL")
                        .font(.custom("LOT", size: 22))
                        .kerning(2)
                        .foregroundColor(.black)
                }
                
                // Main content area
                ZStack {
                    // Background
                    Color.white
                        .edgesIgnoringSafeArea(.all)
                    
                    // Tab content
                    VStack {
                        if selectedTab == 0 {
                            ResultsView()
                        } else if selectedTab == 1 {
                            RoutineView()
                        } else if selectedTab == 2 {
                            HistoryView()
                        } else if selectedTab == 3 {
                            SettingsView()
                        }
                    }
                    .padding(.top, 10)
                }
                
                // Tab bar
                ZStack {
                    Rectangle()
                        .fill(Color.white)
                        .edgesIgnoringSafeArea(.bottom)
                        .frame(height: 70)
                        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: -5)
                    
                    HStack {
                        TabButton(iconName: "house.fill", title: "Results", isSelected: selectedTab == 0) {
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
                }
            }
            .background(Color.white.edgesIgnoringSafeArea(.all))
            
            // Floating scan button
            VStack {
                Spacer()
                
                Button(action: {
                    showingScanSheet = true
                }) {
                    ZStack {
                        Circle()
                            .fill(Color.black)
                            .frame(width: 60, height: 60)
                            .shadow(color: Color.black.opacity(0.3), radius: 5, x: 0, y: 3)
                        
                        Image(systemName: "camera.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.white)
                    }
                }
                .padding(.bottom, 35)
            }
        }
        .sheet(isPresented: $showingScanSheet) {
            ScannerView(isPresented: $showingScanSheet)
        }
    }
}
