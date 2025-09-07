import SwiftUI

struct HistoryView: View {
    @StateObject private var scanHistoryService = ScanHistoryService.shared
    @State private var selectedSession: AnalysisSession?
    @State private var showingSessionDetail = false
    @State private var hasLoadedData = false
    
    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 24) {
                    // Header - matches your other pages
                    VStack(spacing: 8) {
                        Text("Hair Analysis")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.black)
                        
                        Text("Track your hair health journey")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.gray)
                    }
                    .padding(.top, 20)
                    
                    // Progress Overview Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Progress Overview")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.black)
                            
                            Spacer()
                            
                            Text("Last 6 months")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.gray)
                        }
                        
                        ModernHairHealthGraph()
                    }
                    .padding(.horizontal, 20)
                    
                    // Recent Analysis Sessions Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Recent Analysis")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.black)
                            
                            Spacer()
                            
                            Text("\(scanHistoryService.analysisSessions.filter { $0.hasCompleteAnalysis }.count) sessions")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.gray)
                        }
                        .padding(.horizontal, 20)
                        
                        VStack(spacing: 12) {
                            if scanHistoryService.isLoading && !hasLoadedData {
                                // Loading state
                                VStack(spacing: 16) {
                                    ProgressView()
                                        .scaleEffect(1.2)
                                    
                                    Text("Loading analysis sessions...")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.gray)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 40)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(Color.gray.opacity(0.1))
                                )
                                .padding(.horizontal, 20)
                            } else if scanHistoryService.analysisSessions.isEmpty && hasLoadedData {
                                // No sessions placeholder
                                VStack(spacing: 16) {
                                    Image(systemName: "camera")
                                        .font(.system(size: 48))
                                        .foregroundColor(.gray)
                                    
                                    Text("No analysis sessions yet")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(.gray)
                                    
                                    Text("Complete your first hair analysis to see your history here")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 20)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 40)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(Color.gray.opacity(0.1))
                                )
                                .padding(.horizontal, 20)
                            } else if hasLoadedData {
                                // Analysis sessions list
                                LazyVStack(spacing: 12) {
                                    ForEach(scanHistoryService.recentSessions) { session in
                                        ModernAnalysisSessionCard(session: session) {
                                            print("🔍 Debug - Card tapped for session: \(session.id)")
                                            selectedSession = session
                                            showingSessionDetail = true
                                        }
                                    }
                                }
                                .padding(.horizontal, 20)
                            }
                        }
                    }
                    
                    // Bottom padding for tab bar
                    Rectangle()
                        .fill(Color.clear)
                        .frame(height: 100)
                }
            }
        }
        .background(Color.white)
        .ignoresSafeArea(.keyboard)
        .onAppear {
            if !hasLoadedData {
                Task {
                    await scanHistoryService.fetchScanHistory()
                    // Preload images for better performance
                    let imageUrls = scanHistoryService.analysisSessions.flatMap { session in
                        session.scans.map { $0.imageURL }
                    }
                    ImageCacheManager.shared.preloadImages(from: imageUrls)
                    hasLoadedData = true
                }
            } else {
                // Only refresh if it's been more than 30 seconds since last load
                let lastRefreshTime = UserDefaults.standard.object(forKey: "lastHistoryRefresh") as? Date ?? Date.distantPast
                let timeSinceLastRefresh = Date().timeIntervalSince(lastRefreshTime)
                
                if timeSinceLastRefresh > 30 {
                    Task {
                        await scanHistoryService.fetchScanHistory()
                        UserDefaults.standard.set(Date(), forKey: "lastHistoryRefresh")
                    }
                }
                
                // Preload images even if data is already loaded for better performance
                let imageUrls = scanHistoryService.analysisSessions.flatMap { session in
                    session.scans.map { $0.imageURL }
                }
                ImageCacheManager.shared.preloadImages(from: imageUrls)
            }
        }
        .sheet(item: $selectedSession) { session in
            AnalysisSessionDetailView(session: session)
                .onAppear {
                    print("🔍 Debug - AnalysisSessionDetailView appeared for session: \(session.id)")
                    print("🔍 Debug - Session has \(session.scans.count) scans")
                    print("🔍 Debug - Session has analysis results: \(session.hasCompleteAnalysis)")
                    
                    // Preload overlay images for instant loading when tapped
                    let sortedScans = session.scans.sorted { scan1, scan2 in
                        let type1 = scan1.scanType.lowercased()
                        let type2 = scan2.scanType.lowercased()
                        
                        // For beard sessions, ensure Front view comes before Side view
                        if session.sessionType == .beard {
                            if type1.contains("front") && type2.contains("side") {
                                return true
                            }
                            if type1.contains("side") && type2.contains("front") {
                                return false
                            }
                        }
                        
                        // For hair sessions, maintain the order: Front, Side, Back, Top
                        if session.sessionType == .hair {
                            let order = ["front", "side", "back", "top", "crown"]
                            let index1 = order.firstIndex(of: type1) ?? 999
                            let index2 = order.firstIndex(of: type2) ?? 999
                            return index1 < index2
                        }
                        
                        // Default to original order
                        return scan1.createdAt < scan2.createdAt
                    }
                    let imageUrls = sortedScans.map { $0.imageURL }
                    ImageCacheManager.shared.preloadImages(from: imageUrls)
                }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("AnalysisCompleted"))) { _ in
            // Refresh scan history when new analysis is completed
            Task {
                await scanHistoryService.fetchScanHistory()
            }
        }
    }
}

// MARK: - Modern Analysis Session Card
struct ModernAnalysisSessionCard: View {
    let session: AnalysisSession
    let onTap: () -> Void
    
    private var isEyebrowSession: Bool {
        return session.sessionType == .eyebrow
    }
    
    private var isBeardSession: Bool {
        return session.sessionType == .beard
    }
    
    private var sessionTitle: String {
        switch session.sessionType {
        case .hair:
            return "Hair Analysis Session"
        case .eyebrow:
            return "Eyebrow Analysis Session"
        case .beard:
            return "Beard Analysis Session"
        }
    }
    
    private var sessionIcon: String {
        switch session.sessionType {
        case .hair:
            return "person.crop.circle" // Person profile for hair analysis
        case .eyebrow:
            return "eye" // Eye for eyebrow analysis
        case .beard:
            return "person.crop.circle.badge.checkmark" // Person with checkmark for beard
        }
    }
    
    private var sessionGradient: LinearGradient {
        switch session.sessionType {
        case .hair:
            return LinearGradient(
                colors: [Color(red: 0.2, green: 0.6, blue: 0.8), Color(red: 0.25, green: 0.70, blue: 0.45)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .eyebrow:
            return LinearGradient(
                colors: [Color(red: 0.6, green: 0.4, blue: 0.8), Color(red: 0.8, green: 0.6, blue: 1.0)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .beard:
            return LinearGradient(
                colors: [Color(red: 0.2, green: 0.4, blue: 0.8), Color(red: 0.4, green: 0.6, blue: 1.0)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Session logo with gradient
                ZStack {
                    Circle()
                        .fill(sessionGradient)
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: sessionIcon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                }
                
                // Session details
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(sessionTitle)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.black)
                        
                        Spacer()
                        
                        Text(session.timeAgo)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.gray)
                    }
                    
                    Text(session.formattedDate)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundColor(.gray)
                }
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.gray)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Analysis Preview Item
struct AnalysisPreviewItem: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.gray)
            
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.black)
        }
    }
}

// MARK: - Analysis Session Detail View
struct AnalysisSessionDetailView: View {
    let session: AnalysisSession
    @Environment(\.presentationMode) var presentationMode
    @State private var selectedImage: UIImage?
    @State private var showingImageOverlay = false
    @StateObject private var analysisService = AnalysisService.shared
    
    private var isEyebrowSession: Bool {
        return session.sessionType == .eyebrow
    }
    
    private var isBeardSession: Bool {
        return session.sessionType == .beard
    }
    
    private var sessionTitle: String {
        switch session.sessionType {
        case .hair:
            return "Hair Analysis Session"
        case .eyebrow:
            return "Eyebrow Analysis Session"
        case .beard:
            return "Beard Analysis Session"
        }
    }
    
    private var sortedScans: [ScanHistoryItem] {
        // Sort scans to ensure proper order: Front view first, then Side view for beard sessions
        return session.scans.sorted { scan1, scan2 in
            let type1 = scan1.scanType.lowercased()
            let type2 = scan2.scanType.lowercased()
            
            // For beard sessions, ensure Front view comes before Side view
            if session.sessionType == .beard {
                if type1.contains("front") && type2.contains("side") {
                    return true
                }
                if type1.contains("side") && type2.contains("front") {
                    return false
                }
            }
            
            // For hair sessions, maintain the order: Front, Side, Back, Top
            if session.sessionType == .hair {
                let order = ["front", "side", "back", "top", "crown"]
                let index1 = order.firstIndex(of: type1) ?? 999
                let index2 = order.firstIndex(of: type2) ?? 999
                return index1 < index2
            }
            
            // Default to original order
            return scan1.createdAt < scan2.createdAt
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // Main content
                ScrollView {
                    VStack(spacing: 24) {
                        // Pull-to-dismiss indicator
                        VStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 2.5)
                                .fill(Color.gray.opacity(0.3))
                                .frame(width: 36, height: 5)
                        }
                        .padding(.top, 4)
                        .padding(.bottom, 8)
                        
                        // Header Section
                        VStack(spacing: 12) {
                            Text(sessionTitle)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.black)
                            
                            Text(session.formattedDate)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.gray)
                            
                            HStack(spacing: 16) {
                                Label("\(session.scans.count) scans", systemImage: "camera")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.blue)
                                
                                if session.hasCompleteAnalysis {
                                    Label("AI Analysis", systemImage: "brain.head.profile")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.green)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        // Scans Section
                        VStack(alignment: .leading, spacing: 16) {
                            Text(session.sessionType == .hair ? "Hair Scans" : session.sessionType == .eyebrow ? "Eyebrow Scans" : "Beard Scans")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 20)
                            
                            LazyVGrid(columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ], spacing: 12) {
                                ForEach(sortedScans) { scan in
                                    ScanThumbnailCard(scan: scan) {
                                        // Load and show overlay image
                                        loadOverlayImage(from: scan.imageURL)
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        
                        // AI Analysis Results Section
                        if session.hasCompleteAnalysis {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("AI Analysis Results")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 20)
                                
                                if session.sessionType == .hair, let analysis = session.hairAnalysisResults {
                                    // Show hair analysis results
                                    LazyVGrid(columns: [
                                        GridItem(.flexible()),
                                        GridItem(.flexible())
                                    ], spacing: 12) {
                                        AnalysisResultCard(
                                            title: "Hair Type",
                                            value: analysis.hairType.value,
                                            insight: analysis.hairType.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Porosity",
                                            value: analysis.porosity.value,
                                            insight: analysis.porosity.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Hair Health",
                                            value: "\(analysis.hairHealth.numericValue ?? 0)%",
                                            insight: analysis.hairHealth.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Hair Density",
                                            value: "\(analysis.hairDensity.numericValue ?? 0)%",
                                            insight: analysis.hairDensity.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Hairline Recession",
                                            value: "\(analysis.hairlineRecession.numericValue ?? 0)%",
                                            insight: analysis.hairlineRecession.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Crown Thinning",
                                            value: "\(analysis.crownThinning.numericValue ?? 0)%",
                                            insight: analysis.crownThinning.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Hair Thickness",
                                            value: "\(analysis.hairThickness.numericValue ?? 0)%",
                                            insight: analysis.hairThickness.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Scalp Condition",
                                            value: "\(analysis.scalpCondition.numericValue ?? 0)%",
                                            insight: analysis.scalpCondition.insight
                                        )
                                    }
                                    .padding(.horizontal, 20)
                                } else if session.sessionType == .eyebrow, let eyebrowResults = session.eyebrowAnalysisResults {
                                    // Show eyebrow analysis results
                                    LazyVGrid(columns: [
                                        GridItem(.flexible()),
                                        GridItem(.flexible())
                                    ], spacing: 12) {
                                        AnalysisResultCard(
                                            title: "Brow Shape",
                                            value: eyebrowResults.browShape.value,
                                            insight: eyebrowResults.browShape.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Brow Density",
                                            value: "\(eyebrowResults.browDensity.numericValue ?? 0)%",
                                            insight: eyebrowResults.browDensity.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Symmetry",
                                            value: "\(eyebrowResults.symmetry.numericValue ?? 0)%",
                                            insight: eyebrowResults.symmetry.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Hair Health",
                                            value: "\(eyebrowResults.hairHealth.numericValue ?? 0)%",
                                            insight: eyebrowResults.hairHealth.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Brow Length",
                                            value: eyebrowResults.browLength.value,
                                            insight: eyebrowResults.browLength.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Arch Height",
                                            value: "\(eyebrowResults.archHeight.numericValue ?? 0)%",
                                            insight: eyebrowResults.archHeight.insight
                                        )
                                    }
                                    .padding(.horizontal, 20)
                                } else if session.sessionType == .beard, let beardResults = session.beardAnalysisResults {
                                    // Show beard analysis results
                                    LazyVGrid(columns: [
                                        GridItem(.flexible()),
                                        GridItem(.flexible())
                                    ], spacing: 12) {
                                        AnalysisResultCard(
                                            title: "Coverage",
                                            value: "\(beardResults.coverage.numericValue ?? 0)%",
                                            insight: beardResults.coverage.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Texture",
                                            value: beardResults.texture.value,
                                            insight: beardResults.texture.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Density",
                                            value: "\(beardResults.density.numericValue ?? 0)%",
                                            insight: beardResults.density.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Health",
                                            value: "\(beardResults.health.numericValue ?? 0)%",
                                            insight: beardResults.health.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Growth Pattern",
                                            value: beardResults.growthPattern.value,
                                            insight: beardResults.growthPattern.insight
                                        )
                                        
                                        AnalysisResultCard(
                                            title: "Mustache",
                                            value: "\(beardResults.mustache.numericValue ?? 0)%",
                                            insight: beardResults.mustache.insight
                                        )
                                    }
                                    .padding(.horizontal, 20)
                                }
                            }
                        } else {
                            // No analysis available
                            VStack(spacing: 16) {
                                Image(systemName: "brain.head.profile")
                                    .font(.system(size: 48))
                                    .foregroundColor(.gray)
                                
                                Text("No AI Analysis Available")
                                    .font(.system(size: 18, weight: .medium))
                                    .foregroundColor(.gray)
                                
                                Text("This session doesn't have AI analysis results yet")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.gray.opacity(0.1))
                            )
                            .padding(.horizontal, 20)
                        }
                        
                        // Bottom padding
                        Rectangle()
                            .fill(Color.clear)
                            .frame(height: 40)
                    }
                }
                .background(Color.white)
                
                // Image overlay
                if showingImageOverlay, let image = selectedImage {
                    Color.black.opacity(0.7)
                        .ignoresSafeArea()
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                showingImageOverlay = false
                                selectedImage = nil
                            }
                        }
                    
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: UIScreen.main.bounds.width * 0.9, maxHeight: UIScreen.main.bounds.height * 0.7)
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
                        .scaleEffect(showingImageOverlay ? 1.0 : 0.8)
                        .opacity(showingImageOverlay ? 1.0 : 0.0)
                        .animation(.easeInOut(duration: 0.3), value: showingImageOverlay)
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    private func loadOverlayImage(from urlString: String) {
        // Use the ImageCacheManager for better performance
        ImageCacheManager.shared.loadImage(from: urlString) { loadedImage in
            DispatchQueue.main.async {
                if let image = loadedImage {
                    self.selectedImage = image
                    withAnimation(.easeInOut(duration: 0.2)) {
                        self.showingImageOverlay = true
                    }
                }
            }
        }
    }
}

// MARK: - Image Cache Manager
class ImageCacheManager: ObservableObject {
    static let shared = ImageCacheManager()
    let cache = NSCache<NSString, UIImage>()
    private var loadingTasks: [String: URLSessionDataTask] = [:]
    private var preloadedImages: Set<String> = []
    private let queue = DispatchQueue(label: "ImageCacheManager", attributes: .concurrent)
    
    private init() {
        cache.countLimit = 200 // Increased cache limit for better performance
        cache.totalCostLimit = 50 * 1024 * 1024 // 50MB limit
    }
    
    func loadImage(from urlString: String, completion: @escaping (UIImage?) -> Void) {
        guard let url = URL(string: urlString) else {
            completion(nil)
            return
        }
        
        // Check cache first
        if let cachedImage = cache.object(forKey: urlString as NSString) {
            completion(cachedImage)
            return
        }
        
        // Use queue for thread safety
        queue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
        
        // Cancel existing task if any
            self.loadingTasks[urlString]?.cancel()
        
        let task = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            DispatchQueue.main.async {
                    guard let self = self else { return }
                    
                if let data = data, let image = UIImage(data: data) {
                        self.cache.setObject(image, forKey: urlString as NSString)
                    completion(image)
                } else {
                    completion(nil)
                }
                    
                    self.queue.async(flags: .barrier) {
                        self.loadingTasks.removeValue(forKey: urlString)
                    }
            }
        }
        
            self.loadingTasks[urlString] = task
        task.resume()
        }
    }
    
    func preloadImages(from urls: [String]) {
        queue.async { [weak self] in
            guard let self = self else { return }
            
        // Filter out already preloaded images
            let newUrls = urls.filter { !self.preloadedImages.contains($0) }
        
        print("🖼️ Preloading \(newUrls.count) new images (skipping \(urls.count - newUrls.count) already cached)")
        
        // Process images in batches to avoid overwhelming the system
        let batchSize = 5
        let batches = newUrls.chunked(into: batchSize)
        
        for batch in batches {
                Task(priority: .background) { [weak self] in
                    guard let self = self else { return }
                    
                await withTaskGroup(of: Void.self) { group in
                    for url in batch {
                            group.addTask { [weak self] in
                                guard let self = self else { return }
                                
                                // Mark as preloaded before loading
                                self.queue.async(flags: .barrier) {
                            self.preloadedImages.insert(url)
                                }
                                
                                // Load image with proper weak self capture
                            self.loadImage(from: url) { _ in
                                // Completion is handled in loadImage
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    func clearCache() {
        queue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            self.cache.removeAllObjects()
            self.preloadedImages.removeAll()
            self.loadingTasks.values.forEach { $0.cancel() }
            self.loadingTasks.removeAll()
        }
    }
}

// MARK: - Array Extension for Chunking
extension Array {
    func chunked(into size: Int) -> [[Element]] {
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}

// MARK: - Scan Thumbnail Card
struct ScanThumbnailCard: View {
    let scan: ScanHistoryItem
    let onTap: () -> Void
    @State private var image: UIImage?
    @State private var isLoading = true
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.1))
                    .frame(height: 120)
                
                if let image = image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 120)
                        .clipped()
                        .cornerRadius(12)
                        .transition(.opacity.combined(with: .scale))
                } else if isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                        .transition(.opacity)
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 24))
                        .foregroundColor(.gray)
                        .transition(.opacity)
                }
            }
            .onTapGesture {
                onTap()
            }
            
            Text(scan.scanTypeTitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.black)
            
            Text(scan.timeAgo)
                .font(.system(size: 10, weight: .regular))
                .foregroundColor(.gray)
        }
        .onAppear {
            loadImage()
        }
    }
    
    private func loadImage() {
        // Check if image is already cached
        if let cachedImage = ImageCacheManager.shared.cache.object(forKey: scan.imageURL as NSString) {
            DispatchQueue.main.async {
            self.image = cachedImage
            self.isLoading = false
            }
            return
        }
        
        isLoading = true
        ImageCacheManager.shared.loadImage(from: scan.imageURL) { loadedImage in
            DispatchQueue.main.async {
            withAnimation(.easeInOut(duration: 0.2)) {
                self.image = loadedImage
                self.isLoading = false
                }
            }
        }
    }
}

// MARK: - Analysis Result Card
struct AnalysisResultCard: View {
    let title: String
    let value: String
    let insight: String
    @State private var showingDetailSheet = false
    
    // Create a short subtitle from the insight
    private var shortSubtitle: String {
        let words = insight.components(separatedBy: " ")
        if words.count <= 4 {
            return insight
        } else {
            return words.prefix(4).joined(separator: " ") + "..."
        }
    }
    
    // Get color based on the title for consistent theming
    private var cardColor: Color {
        let titleLower = title.lowercased()
        if titleLower.contains("health") || titleLower.contains("condition") {
            return Color(red: 0.25, green: 0.70, blue: 0.45) // Green
        } else if titleLower.contains("density") || titleLower.contains("thickness") {
            return Color(red: 0.2, green: 0.6, blue: 0.8) // Blue
        } else if titleLower.contains("recession") || titleLower.contains("thinning") {
            return Color(red: 0.9, green: 0.4, blue: 0.2) // Orange
        } else if titleLower.contains("shape") || titleLower.contains("pattern") {
            return Color(red: 0.6, green: 0.4, blue: 0.8) // Purple
        } else if titleLower.contains("symmetry") || titleLower.contains("coverage") {
            return Color(red: 0.8, green: 0.6, blue: 0.2) // Gold
        } else {
            return Color(red: 0.4, green: 0.4, blue: 0.6) // Default gray-blue
        }
    }
    
    var body: some View {
        Button(action: {
            showingDetailSheet = true
        }) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.gray)
                    .lineLimit(1)
                
                Text(value)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)
                    .lineLimit(1)
                
                Text(shortSubtitle)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(.gray)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 80, alignment: .topLeading)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(cardColor.opacity(0.3), lineWidth: 1.5)
                    )
                    .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .sheet(isPresented: $showingDetailSheet) {
            AnalysisDetailSheet(
                title: title,
                value: value,
                insight: insight,
                cardColor: cardColor
            )
        }
    }
}

// MARK: - Analysis Detail Sheet
struct AnalysisDetailSheet: View {
    let title: String
    let value: String
    let insight: String
    let cardColor: Color
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.white.ignoresSafeArea()
                
                VStack(alignment: .leading, spacing: 0) {
                    // Header with color accent
                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(cardColor)
                            .frame(height: 4)
                        
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(title)
                                        .font(.system(size: 28, weight: .bold))
                                        .foregroundColor(.black)
                                    
                                    Text(value)
                                        .font(.system(size: 36, weight: .bold))
                                        .foregroundColor(cardColor)
                                }
                                
                                Spacer()
                                
                                // Close button
                                Button(action: {
                                    dismiss()
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 24))
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 20)
                        .padding(.bottom, 24)
                    }
                    .background(Color.white)
                    
                    // Content divider
                    Rectangle()
                        .fill(Color.gray.opacity(0.1))
                        .frame(height: 1)
                    
                    // Analysis details
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Image(systemName: "brain.head.profile")
                                        .font(.system(size: 20, weight: .medium))
                                        .foregroundColor(cardColor)
                                    
                                    Text("AI Analysis Details")
                                        .font(.system(size: 20, weight: .semibold))
                                        .foregroundColor(.black)
                                }
                                
                                Text(insight)
                                    .font(.system(size: 16, weight: .regular))
                                    .foregroundColor(.black)
                                    .lineLimit(nil)
                                    .multilineTextAlignment(.leading)
                                    .padding(.leading, 28)
                            }
                            
                            // Additional context section
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Image(systemName: "info.circle")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(cardColor)
                                    
                                    Text("What This Means")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.black)
                                }
                                
                                Text("This analysis was performed using advanced AI technology to provide you with detailed insights about your hair, eyebrow, or beard characteristics. The results are based on visual analysis of your uploaded photos.")
                                    .font(.system(size: 14, weight: .regular))
                                    .foregroundColor(.gray)
                                    .lineLimit(nil)
                                    .multilineTextAlignment(.leading)
                                    .padding(.leading, 28)
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 24)
                        .padding(.bottom, 40)
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Extensions
extension ScanHistoryItem {
    var scanTypeTitle: String {
        switch scanType.lowercased() {
        case "front":
            return "Front View"
        case "side":
            return "Side View"
        case "back":
            return "Back View"
        case "top":
            return "Top View"
        case "front view":
            return "Front View"
        case "side view":
            return "Side View"
        case "back view":
            return "Back View"
        case "top view":
            return "Top View"
        case "crown view":
            return "Crown View"
        case "eyebrow view":
            return "Eyebrow Scan"
        case "eyebrow":
            return "Eyebrow Scan"
        default:
            if scanType.lowercased().contains("eyebrow") {
                return "Eyebrow Scan"
            }
            return "Hair Scan"
        }
    }
}

// MARK: - Modern Hair Health Graph
struct ModernHairHealthGraph: View {
    @State private var animationProgress: Double = 0
    @State private var selectedDataPoint: Int? = nil
    @StateObject private var scanHistoryService = ScanHistoryService.shared
    
    private var dataPoints: [(month: String, score: Int, improvement: String)] {
        let progressData = scanHistoryService.getProgressData()
        
        // If no real data, show placeholder data
        if progressData.isEmpty {
            return [
                (month: "No Data", score: 0, improvement: "+0%")
            ]
        }
        
        return progressData
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Y-axis labels
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    ForEach((0...4).reversed(), id: \.self) { index in
                        Text("\(index * 25)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.gray)
                            .frame(height: 28)
                    }
                }
                .frame(width: 30)
                
                // Interactive Line Chart
                ZStack {
                    // Grid lines
                    VStack(spacing: 0) {
                        ForEach(0..<5) { _ in
                            Rectangle()
                                .fill(Color.gray.opacity(0.1))
                                .frame(height: 1)
                            Spacer()
                        }
                    }
                    .frame(height: 140)
                    
                    // Line chart
                    GeometryReader { geometry in
                        let width = geometry.size.width
                        let height = geometry.size.height
                        let stepX = dataPoints.count > 1 ? width / CGFloat(dataPoints.count - 1) : width
                        
                        // Line path
                        Path { path in
                            for (index, point) in dataPoints.enumerated() {
                                let x = CGFloat(index) * stepX
                                let y = height - (CGFloat(point.score) / 100.0 * height)
                                
                                if index == 0 {
                                    path.move(to: CGPoint(x: x, y: y))
                                } else {
                                    path.addLine(to: CGPoint(x: x, y: y))
                                }
                            }
                        }
                        .trim(from: 0, to: animationProgress)
                        .stroke(
                            LinearGradient(
                                colors: [Color(red: 0.2, green: 0.6, blue: 0.8), Color(red: 0.25, green: 0.70, blue: 0.45)],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                        )
                        
                        // Data points
                        ForEach(0..<dataPoints.count, id: \.self) { index in
                            let point = dataPoints[index]
                            let x = CGFloat(index) * stepX
                            let y = height - (CGFloat(point.score) / 100.0 * height)
                            
                            Button(action: {
                                withAnimation(.spring(response: 0.3)) {
                                    selectedDataPoint = selectedDataPoint == index ? nil : index
                                }
                            }) {
                                ZStack {
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 12, height: 12)
                                        .shadow(color: .black.opacity(0.1), radius: 2)
                                    
                                    Circle()
                                        .fill(Color(red: 0.2, green: 0.6, blue: 0.8))
                                        .frame(width: 6, height: 6)
                                    
                                    if selectedDataPoint == index {
                                        Circle()
                                            .stroke(Color(red: 0.2, green: 0.6, blue: 0.8), lineWidth: 2)
                                            .frame(width: 16, height: 16)
                                    }
                                }
                            }
                            .position(x: x, y: y)
                            .scaleEffect(selectedDataPoint == index ? 1.2 : 1.0)
                            .animation(.spring(response: 0.3), value: selectedDataPoint)
                        }
                        
                        // Selected point info
                        if let selectedIndex = selectedDataPoint {
                            let point = dataPoints[selectedIndex]
                            let x = CGFloat(selectedIndex) * stepX
                            let y = height - (CGFloat(point.score) / 100.0 * height)
                            
                            VStack(spacing: 4) {
                                Text("\(point.score)%")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.black)
                                
                                Text(point.improvement)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(point.improvement.contains("+") ? .green : .red)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.white)
                                    .shadow(color: .black.opacity(0.1), radius: 4)
                            )
                            .position(x: x, y: max(30, y - 40))
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .frame(height: 140)
                }
            }
            
            // X-axis labels
            HStack {
                ForEach(0..<dataPoints.count, id: \.self) { index in
                    Text(dataPoints[index].month)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.gray)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 8)
            
            // Summary stats
            HStack(spacing: 20) {
                VStack(spacing: 4) {
                    Text("Current")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.gray)
                    
                    Text("\(currentScore)%")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.black)
                }
                
                VStack(spacing: 4) {
                    Text("Best")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.gray)
                    
                    Text("\(bestScore)%")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color(red: 0.25, green: 0.70, blue: 0.45))
                }
                
                VStack(spacing: 4) {
                    Text("Trend")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.gray)
                    
                    HStack(spacing: 2) {
                        Image(systemName: trendIcon)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(trendColor)
                        
                        Text(trendText)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(trendColor)
                    }
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.vertical, 16)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5)) {
                animationProgress = 1.0
            }
        }
    }
    
    // Computed properties for summary stats
    private var currentScore: Int {
        return dataPoints.last?.score ?? 0
    }
    
    private var bestScore: Int {
        return dataPoints.map { $0.score }.max() ?? 0
    }
    
    private var trendText: String {
        guard dataPoints.count >= 2 else { return "+0%" }
        
        let current = dataPoints.last?.score ?? 0
        let previous = dataPoints[dataPoints.count - 2].score
        let difference = current - previous
        
        if difference > 0 {
            return "+\(difference)%"
        } else if difference < 0 {
            return "\(difference)%"
        } else {
            return "+0%"
        }
    }
    
    private var trendIcon: String {
        guard dataPoints.count >= 2 else { return "arrow.up.right" }
        
        let current = dataPoints.last?.score ?? 0
        let previous = dataPoints[dataPoints.count - 2].score
        
        if current > previous {
            return "arrow.up.right"
        } else if current < previous {
            return "arrow.down.right"
        } else {
            return "arrow.right"
        }
    }
    
    private var trendColor: Color {
        guard dataPoints.count >= 2 else { return Color(red: 0.25, green: 0.70, blue: 0.45) }
        
        let current = dataPoints.last?.score ?? 0
        let previous = dataPoints[dataPoints.count - 2].score
        
        if current > previous {
            return Color(red: 0.25, green: 0.70, blue: 0.45)
        } else if current < previous {
            return .red
        } else {
            return .gray
        }
    }
}

