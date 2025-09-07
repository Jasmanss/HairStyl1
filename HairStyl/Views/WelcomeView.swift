import SwiftUI

struct WelcomeView: View {
    @State private var currentPage = 0
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            Color.white
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Page content
                TabView(selection: $currentPage) {
                    // Page 1 - Results
                    WelcomePageView(
                        imageName: "results1",
                        title: "Welcome to Hairstyle",
                        subtitle: "Your Personal Hair Analysis"
                    )
                    .tag(0)
                    
                    // Page 2 - Routine
                    WelcomePageView(
                        imageName: "routine1",
                        title: "Personalized Routines",
                        subtitle: "Custom Care Plans"
                    )
                    .tag(1)
                    
                    // Page 3 - History
                    WelcomePageView(
                        imageName: "History1",
                        title: "Track Your Journey",
                        subtitle: "Progress Over Time"
                    )
                    .tag(2)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.5), value: currentPage)
                
                // Bottom section with indicators and button
                VStack(spacing: 30) {
                    // Page indicators
                    HStack(spacing: 8) {
                        ForEach(0..<3) { index in
                            Circle()
                                .fill(index == currentPage ? Color.black : Color.gray.opacity(0.3))
                                .frame(width: 8, height: 8)
                                .scaleEffect(index == currentPage ? 1.2 : 1.0)
                                .animation(.easeInOut(duration: 0.3), value: currentPage)
                        }
                    }
                    
                    // Continue/Get Started button
                    Button(action: {
                        if currentPage < 2 {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentPage += 1
                            }
                        } else {
                            // Handle getting started - navigate to main app
                            print("Get Started tapped")
                        }
                    }) {
                        Text(currentPage < 2 ? "Continue" : "Get Started")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color.black)
                            .cornerRadius(25)
                    }
                    .padding(.horizontal, 40)
                    .scaleEffect(isAnimating ? 0.95 : 1.0)
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.1)) {
                            isAnimating = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            withAnimation(.easeInOut(duration: 0.1)) {
                                isAnimating = false
                            }
                        }
                    }
                }
                .padding(.bottom, 50)
            }
        }
    }
}

struct WelcomePageView: View {
    let imageName: String
    let title: String
    let subtitle: String
    
    var body: some View {
        VStack(spacing: 0) {
            // Large app mockup image
            Image(imageName)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: .infinity)
                .frame(height: UIScreen.main.bounds.height * 0.55)
                .cornerRadius(25)
                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                .padding(.horizontal, 15)
                .padding(.top, 40)
            
            Spacer()
            
            // Text content
            VStack(spacing: 12) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.black)
                
                Text(subtitle)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.gray)
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 40)
        }
    }
}

struct WelcomeView_Previews: PreviewProvider {
    static var previews: some View {
        WelcomeView()
    }
} 
