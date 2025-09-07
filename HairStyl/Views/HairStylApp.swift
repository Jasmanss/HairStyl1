import SwiftUI
import RevenueCat

@main
struct HairStylApp: App {
    
    init() {
        // RevenueCat configuration is now handled in RevenueCatService
        // No need to configure here anymore - the service handles it
    }

    var body: some Scene {
        WindowGroup {
            SplashScreenView()
                .environmentObject(RevenueCatService.shared)
                .environmentObject(UserDataManager.shared)
        }
    }
}
