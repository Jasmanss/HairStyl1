import Foundation
import SwiftUI

// MARK: - Scan History Models
struct ScanHistoryItem: Identifiable, Codable {
    let id: String
    let scanType: String
    let imageURL: String
    let createdAt: Date
    let analysisResults: HairAnalysisResult?
    
    init(id: String, scanType: String, imageURL: String, createdAt: Date, analysisResults: HairAnalysisResult? = nil) {
        self.id = id
        self.scanType = scanType
        self.imageURL = imageURL
        self.createdAt = createdAt
        self.analysisResults = analysisResults
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: createdAt)
    }
    
    var timeAgo: String {
        let now = Date()
        let timeInterval = now.timeIntervalSince(createdAt)
        
        if timeInterval < 60 {
            return "Just now"
        } else if timeInterval < 3600 {
            let minutes = Int(timeInterval / 60)
            return "\(minutes)m ago"
        } else if timeInterval < 86400 {
            let hours = Int(timeInterval / 3600)
            return "\(hours)h ago"
        } else {
            let days = Int(timeInterval / 86400)
            return "\(days)d ago"
        }
    }
}

// MARK: - Session Type
enum SessionType: String, Codable {
    case hair = "hair"
    case eyebrow = "eyebrow"
    case beard = "beard"
}

// MARK: - Analysis Session Model
struct AnalysisSession: Identifiable, Codable {
    let id: String
    let sessionDate: Date
    let scans: [ScanHistoryItem]
    let hairAnalysisResults: HairAnalysisResult?
    let eyebrowAnalysisResults: EyebrowAnalysisResult?
    let beardAnalysisResults: BeardAnalysisResult?
    let sessionType: SessionType
    
    init(sessionDate: Date, scans: [ScanHistoryItem], hairAnalysisResults: HairAnalysisResult? = nil, eyebrowAnalysisResults: EyebrowAnalysisResult? = nil, beardAnalysisResults: BeardAnalysisResult? = nil, sessionType: SessionType = .hair) {
        self.id = UUID().uuidString
        self.sessionDate = sessionDate
        self.scans = scans
        self.hairAnalysisResults = hairAnalysisResults
        self.eyebrowAnalysisResults = eyebrowAnalysisResults
        self.beardAnalysisResults = beardAnalysisResults
        self.sessionType = sessionType
    }
    
    // Legacy compatibility
    var analysisResults: HairAnalysisResult? {
        return hairAnalysisResults
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: sessionDate)
    }
    
    var timeAgo: String {
        let now = Date()
        let timeInterval = now.timeIntervalSince(sessionDate)
        
        if timeInterval < 60 {
            return "Just now"
        } else if timeInterval < 3600 {
            let minutes = Int(timeInterval / 60)
            return "\(minutes)m ago"
        } else if timeInterval < 86400 {
            let hours = Int(timeInterval / 3600)
            return "\(hours)h ago"
        } else {
            let days = Int(timeInterval / 86400)
            return "\(days)d ago"
        }
    }
    
    var scanTypes: [String] {
        return scans.map { $0.scanType }
    }
    
    var hasCompleteAnalysis: Bool {
        switch sessionType {
        case .hair:
            return hairAnalysisResults != nil
        case .eyebrow:
            return eyebrowAnalysisResults != nil
        case .beard:
            return beardAnalysisResults != nil
        }
    }
}

class ScanHistoryService: ObservableObject {
    static let shared = ScanHistoryService()
    
    @Published var scanHistory: [ScanHistoryItem] = []
    @Published var analysisSessions: [AnalysisSession] = []
    @Published var isLoading = false
    @Published var error: String?
    
    private var hasLoadedData = false
    
    private init() {}
    
    // MARK: - Fetch Scan History
    func fetchScanHistory() async {
        await MainActor.run {
            isLoading = true
            error = nil
        }
        
        do {
            let scans = try await SupabaseAuthService.shared.getScanHistory()
            await MainActor.run {
                self.scanHistory = scans.sorted { $0.createdAt > $1.createdAt }
                self.groupScansIntoAnalysisSessions()
                self.isLoading = false
                self.hasLoadedData = true
                print("📊 Fetched \(scans.count) scans, created \(self.analysisSessions.count) sessions")
            }
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    // MARK: - Force Refresh Scan History
    func forceRefreshScanHistory() async {
        hasLoadedData = false
        await fetchScanHistory()
    }
    
    // MARK: - Group Scans into Analysis Sessions
    private func groupScansIntoAnalysisSessions() {
        // Preserve existing completed sessions
        let existingCompletedSessions = analysisSessions.filter { $0.hasCompleteAnalysis }
        
        var sessions: [AnalysisSession] = []
        var currentSessionScans: [ScanHistoryItem] = []
        var currentSessionDate: Date?
        var currentSessionType: SessionType = .hair
        
        // Sort scans by date to ensure proper grouping
        let sortedScans = scanHistory.sorted { $0.createdAt < $1.createdAt }
        
        for scan in sortedScans {
            let scanType = scan.scanType.lowercased()
            
            // Determine session type based on scan type
            let sessionType: SessionType
            if scanType.contains("eyebrow") {
                sessionType = .eyebrow
            } else if scanType.contains("beard") {
                sessionType = .beard
            } else {
                // For hair scans, check if we have enough scans for a complete session
                sessionType = .hair
            }
            
            // Check if we should start a new session
            let shouldStartNewSession = shouldStartNewSession(for: scan, currentScans: currentSessionScans, currentType: currentSessionType, currentDate: currentSessionDate)
            
            if shouldStartNewSession && !currentSessionScans.isEmpty {
                // Create session from current scans
                let session = createAnalysisSession(from: currentSessionScans, sessionType: currentSessionType, sessionDate: currentSessionDate ?? Date())
                sessions.append(session)
                
                // Reset for new session
                currentSessionScans = []
                currentSessionDate = nil
            }
            
            // Add scan to current session
            currentSessionScans.append(scan)
            if currentSessionDate == nil {
                currentSessionDate = scan.createdAt
            }
            currentSessionType = sessionType
        }
        
        // Add final session if there are remaining scans
        if !currentSessionScans.isEmpty {
            let session = createAnalysisSession(from: currentSessionScans, sessionType: currentSessionType, sessionDate: currentSessionDate ?? Date())
            sessions.append(session)
        }
        
        // Combine existing completed sessions with new sessions, avoiding duplicates
        var allSessions = existingCompletedSessions
        
        for newSession in sessions {
            // Check if this new session is already represented by an existing completed session
            let isAlreadyRepresented = existingCompletedSessions.contains { existingSession in
                if existingSession.sessionType == newSession.sessionType &&
                   existingSession.scans.count == newSession.scans.count {
                    
                    // Compare scan IDs to ensure they are the exact same scans
                    let existingScanIds = Set(existingSession.scans.map { $0.id })
                    let newScanIds = Set(newSession.scans.map { $0.id })
                    
                    return existingScanIds == newScanIds
                }
                return false
            }
            
            if !isAlreadyRepresented {
                allSessions.append(newSession)
            }
        }
        
        // Sort sessions by date (newest first)
        self.analysisSessions = allSessions.sorted { $0.sessionDate > $1.sessionDate }
        
        print("📊 Grouped \(scanHistory.count) scans into \(sessions.count) new sessions, preserved \(existingCompletedSessions.count) existing sessions - Total: \(self.analysisSessions.count)")
        for (index, session) in self.analysisSessions.enumerated() {
            print("  Session \(index + 1): \(session.sessionType.rawValue) - \(session.scans.count) scans - \(session.hasCompleteAnalysis ? "✅" : "❌") analysis")
        }
    }
    
    // MARK: - Determine if we should start a new session
    private func shouldStartNewSession(for scan: ScanHistoryItem, currentScans: [ScanHistoryItem], currentType: SessionType, currentDate: Date?) -> Bool {
        let scanType = scan.scanType.lowercased()
        
        // If no current session, always start new
        if currentScans.isEmpty {
            return false // Don't start new session, this will be the first scan
        }
        
        // Determine session type for this scan
        let sessionType: SessionType
        if scanType.contains("eyebrow") {
            sessionType = .eyebrow
        } else if scanType.contains("beard") {
            sessionType = .beard
        } else {
            sessionType = .hair
        }
        
        // If session type changed, start new session
        if currentType != sessionType {
            return true
        }
        
        // Check time gap (5 minutes)
        if let currentDate = currentDate {
            let timeGap = abs(scan.createdAt.timeIntervalSince(currentDate))
            if timeGap > 300 { // 5 minutes
                return true
            }
        }
        
        // Check if we have enough scans for the current session type
        switch currentType {
        case .hair:
            // Hair sessions should have 4 scans (Front, Side, Back, Top)
            if currentScans.count >= 4 {
                return true
            }
        case .eyebrow:
            // Eyebrow sessions should have 1 scan
            if currentScans.count >= 1 {
                return true
            }
        case .beard:
            // Beard sessions should have 2 scans (Front, Side)
            if currentScans.count >= 2 {
                return true
            }
        }
        
        return false
    }
    
    // MARK: - Create Analysis Session
    private func createAnalysisSession(from scans: [ScanHistoryItem], sessionType: SessionType, sessionDate: Date) -> AnalysisSession {
        // Get analysis results for this session
        let analysisResults = getAnalysisResultsForSession(scans, sessionType: sessionType)
        
        let session = AnalysisSession(
            sessionDate: sessionDate,
            scans: scans,
            hairAnalysisResults: analysisResults.hairResults,
            eyebrowAnalysisResults: analysisResults.eyebrowResults,
            beardAnalysisResults: analysisResults.beardResults,
            sessionType: sessionType
        )
        
        print("📋 Created \(sessionType.rawValue) session with \(scans.count) scans - Analysis: \(session.hasCompleteAnalysis ? "✅" : "❌")")
        
        return session
    }
    
    // MARK: - Get Analysis Results for Session
    private func getAnalysisResultsForSession(_ scans: [ScanHistoryItem], sessionType: SessionType) -> (hairResults: HairAnalysisResult?, eyebrowResults: EyebrowAnalysisResult?, beardResults: BeardAnalysisResult?) {
        // Get the most recent scan date to find matching analysis results
        guard let mostRecentScan = scans.max(by: { $0.createdAt < $1.createdAt }) else {
            return (hairResults: nil, eyebrowResults: nil, beardResults: nil)
        }
        
        let sessionDate = mostRecentScan.createdAt
        
        switch sessionType {
        case .hair:
            // Check if we have stored hair analysis results around this time
            if let lastAnalysisDate = UserDefaults.standard.object(forKey: "lastAnalysisDate") as? Date {
                let timeDifference = abs(lastAnalysisDate.timeIntervalSince(sessionDate))
                if timeDifference <= 600 { // Within 10 minutes
                    // Load the most recent hair analysis results
                    let mostRecentResult = getMostRecentHairAnalysisResult()
                    return (hairResults: mostRecentResult, eyebrowResults: nil, beardResults: nil)
                }
            }
            return (hairResults: nil, eyebrowResults: nil, beardResults: nil)
            
        case .eyebrow:
            // Check if we have stored eyebrow analysis results around this time
            if let lastAnalysisDate = UserDefaults.standard.object(forKey: "lastEyebrowAnalysisDate") as? Date {
                let timeDifference = abs(lastAnalysisDate.timeIntervalSince(sessionDate))
                if timeDifference <= 600 { // Within 10 minutes
                    // Load the most recent eyebrow analysis results
                    let mostRecentResult = getMostRecentEyebrowAnalysisResult()
                    return (hairResults: nil, eyebrowResults: mostRecentResult, beardResults: nil)
                }
            }
            return (hairResults: nil, eyebrowResults: nil, beardResults: nil)
            
        case .beard:
            // Check if we have stored beard analysis results around this time
            if let lastAnalysisDate = UserDefaults.standard.object(forKey: "lastBeardAnalysisDate") as? Date {
                let timeDifference = abs(lastAnalysisDate.timeIntervalSince(sessionDate))
                if timeDifference <= 600 { // Within 10 minutes
                    // Load the most recent beard analysis results
                    let mostRecentResult = getMostRecentBeardAnalysisResult()
                    return (hairResults: nil, eyebrowResults: nil, beardResults: mostRecentResult)
                }
            }
            return (hairResults: nil, eyebrowResults: nil, beardResults: nil)
        }
    }
    
    // MARK: - Get Most Recent Analysis Results
    private func getMostRecentHairAnalysisResult() -> HairAnalysisResult? {
        // Find all analysis result keys
        let allKeys = UserDefaults.standard.dictionaryRepresentation().keys
        let analysisKeys = allKeys.filter { $0.hasPrefix("hairAnalysisResult_") && !$0.hasSuffix("_date") }
        
        var mostRecentResult: HairAnalysisResult?
        var mostRecentDate: Date?
        
        for key in analysisKeys {
            if let data = UserDefaults.standard.data(forKey: key) {
                let dateKey = "\(key)_date"
                if let timestamp = UserDefaults.standard.object(forKey: dateKey) as? Date {
                    do {
                        let decoder = JSONDecoder()
                        let result = try decoder.decode(HairAnalysisResult.self, from: data)
                        
                        if mostRecentDate == nil || timestamp > mostRecentDate! {
                            mostRecentResult = result
                            mostRecentDate = timestamp
                        }
                    } catch {
                        print("❌ Failed to decode hair analysis result for key: \(key)")
                    }
                }
            }
        }
        
        return mostRecentResult
    }
    
    private func getMostRecentEyebrowAnalysisResult() -> EyebrowAnalysisResult? {
        // Find all analysis result keys
        let allKeys = UserDefaults.standard.dictionaryRepresentation().keys
        let analysisKeys = allKeys.filter { $0.hasPrefix("eyebrowAnalysisResult_") && !$0.hasSuffix("_date") }
        
        var mostRecentResult: EyebrowAnalysisResult?
        var mostRecentDate: Date?
        
        for key in analysisKeys {
            if let data = UserDefaults.standard.data(forKey: key) {
                let dateKey = "\(key)_date"
                if let timestamp = UserDefaults.standard.object(forKey: dateKey) as? Date {
                    do {
                        let decoder = JSONDecoder()
                        let result = try decoder.decode(EyebrowAnalysisResult.self, from: data)
                        
                        if mostRecentDate == nil || timestamp > mostRecentDate! {
                            mostRecentResult = result
                            mostRecentDate = timestamp
                        }
                    } catch {
                        print("❌ Failed to decode eyebrow analysis result for key: \(key)")
                    }
                }
            }
        }
        
        return mostRecentResult
    }
    
    private func getMostRecentBeardAnalysisResult() -> BeardAnalysisResult? {
        // Find all analysis result keys
        let allKeys = UserDefaults.standard.dictionaryRepresentation().keys
        let analysisKeys = allKeys.filter { $0.hasPrefix("beardAnalysisResult_") && !$0.hasSuffix("_date") }
        
        var mostRecentResult: BeardAnalysisResult?
        var mostRecentDate: Date?
        
        for key in analysisKeys {
            if let data = UserDefaults.standard.data(forKey: key) {
                let dateKey = "\(key)_date"
                if let timestamp = UserDefaults.standard.object(forKey: dateKey) as? Date {
                    do {
                        let decoder = JSONDecoder()
                        let result = try decoder.decode(BeardAnalysisResult.self, from: data)
                        
                        if mostRecentDate == nil || timestamp > mostRecentDate! {
                            mostRecentResult = result
                            mostRecentDate = timestamp
                        }
                    } catch {
                        print("❌ Failed to decode beard analysis result for key: \(key)")
                    }
                }
            }
        }
        
        return mostRecentResult
    }
    
    // MARK: - Add New Scan
    func addScanToHistory(_ scan: ScanHistoryItem) {
        DispatchQueue.main.async {
            self.scanHistory.insert(scan, at: 0)
            self.groupScansIntoAnalysisSessions()
        }
    }
    
    // MARK: - Add Analysis Session
    func addAnalysisSession(_ session: AnalysisSession) {
        DispatchQueue.main.async {
            // More precise duplicate checking - check for exact same scans by their IDs
            let isDuplicate = self.analysisSessions.contains { existingSession in
                // Check if this is the exact same session by comparing scan IDs
                if existingSession.sessionType == session.sessionType &&
                   existingSession.scans.count == session.scans.count {
                    
                    // Compare scan IDs to ensure they are the exact same scans
                    let existingScanIds = Set(existingSession.scans.map { $0.id })
                    let newScanIds = Set(session.scans.map { $0.id })
                    
                    return existingScanIds == newScanIds
                }
                return false
            }
            
            if !isDuplicate {
                self.analysisSessions.insert(session, at: 0)
                self.analysisSessions = self.analysisSessions.sorted { $0.sessionDate > $1.sessionDate }
                print("📊 Added new \(session.sessionType.rawValue) session - Total sessions: \(self.analysisSessions.count)")
            } else {
                print("📊 Skipped duplicate \(session.sessionType.rawValue) session - Total sessions: \(self.analysisSessions.count)")
            }
        }
    }
    
    // MARK: - Clear History
    func clearHistory() {
        scanHistory.removeAll()
        analysisSessions.removeAll()
    }
    
    // MARK: - Get Session Statistics
    var sessionStatistics: (total: Int, hair: Int, eyebrow: Int, beard: Int) {
        let hairSessions = analysisSessions.filter { $0.sessionType == .hair }.count
        let eyebrowSessions = analysisSessions.filter { $0.sessionType == .eyebrow }.count
        let beardSessions = analysisSessions.filter { $0.sessionType == .beard }.count
        
        return (
            total: analysisSessions.count,
            hair: hairSessions,
            eyebrow: eyebrowSessions,
            beard: beardSessions
        )
    }
    
    // MARK: - Get Recent Sessions
    var recentSessions: [AnalysisSession] {
        // Only return sessions with complete AI analysis results
        let completedSessions = analysisSessions.filter { $0.hasCompleteAnalysis }
        return Array(completedSessions.prefix(5))
    }
    
    // MARK: - Get Session by ID
    func getSession(by id: String) -> AnalysisSession? {
        return analysisSessions.first { $0.id == id }
    }
    
    // MARK: - Progress Tracking
    func getProgressData() -> [(month: String, score: Int, improvement: String)] {
        // Get all completed sessions from the past month
        let oneMonthAgo = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
        let recentSessions = analysisSessions.filter { 
            $0.hasCompleteAnalysis && $0.sessionDate >= oneMonthAgo 
        }.sorted { $0.sessionDate < $1.sessionDate }
        
        // Group sessions by week and calculate average scores
        var weeklyData: [String: [Int]] = [:]
        
        for session in recentSessions {
            let weekKey = formatWeekKey(session.sessionDate)
            let score = calculateOverallScore(for: session)
            weeklyData[weekKey, default: []].append(score)
        }
        
        // Convert to sorted array with improvements
        let sortedWeeks = weeklyData.keys.sorted()
        var progressData: [(month: String, score: Int, improvement: String)] = []
        
        for (index, week) in sortedWeeks.enumerated() {
            let scores = weeklyData[week] ?? []
            let averageScore = scores.isEmpty ? 0 : scores.reduce(0, +) / scores.count
            
            let improvement: String
            if index == 0 {
                improvement = "+0%"
            } else {
                let previousWeek = sortedWeeks[index - 1]
                let previousScores = weeklyData[previousWeek] ?? []
                let previousAverage = previousScores.isEmpty ? 0 : previousScores.reduce(0, +) / previousScores.count
                
                let difference = averageScore - previousAverage
                if difference > 0 {
                    improvement = "+\(difference)%"
                } else if difference < 0 {
                    improvement = "\(difference)%"
                } else {
                    improvement = "+0%"
                }
            }
            
            progressData.append((month: week, score: averageScore, improvement: improvement))
        }
        
        return progressData
    }
    
    private func formatWeekKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd"
        return formatter.string(from: date)
    }
    
    private func calculateOverallScore(for session: AnalysisSession) -> Int {
        switch session.sessionType {
        case .hair:
            guard let analysis = session.hairAnalysisResults else { return 0 }
            let scores = [
                analysis.hairHealth.numericValue ?? 0,
                analysis.hairDensity.numericValue ?? 0,
                // For hairline recession and crown thinning, lower is better, so invert
                100 - (analysis.hairlineRecession.numericValue ?? 0),
                100 - (analysis.crownThinning.numericValue ?? 0),
                analysis.hairThickness.numericValue ?? 0,
                analysis.scalpCondition.numericValue ?? 0
            ]
            return scores.isEmpty ? 0 : scores.reduce(0, +) / scores.count
            
        case .eyebrow:
            guard let analysis = session.eyebrowAnalysisResults else { return 0 }
            let scores = [
                analysis.browDensity.numericValue ?? 0,
                analysis.symmetry.numericValue ?? 0,
                analysis.hairHealth.numericValue ?? 0,
                analysis.archHeight.numericValue ?? 0
            ]
            return scores.isEmpty ? 0 : scores.reduce(0, +) / scores.count
            
        case .beard:
            guard let analysis = session.beardAnalysisResults else { return 0 }
            let scores = [
                analysis.coverage.numericValue ?? 0,
                analysis.density.numericValue ?? 0,
                analysis.health.numericValue ?? 0,
                analysis.mustache.numericValue ?? 0
            ]
            return scores.isEmpty ? 0 : scores.reduce(0, +) / scores.count
        }
    }
    
    // MARK: - Get Most Recent Analysis Results
    func getMostRecentHairAnalysis() -> HairAnalysisResult? {
        let hairSessions = analysisSessions.filter { $0.sessionType == .hair && $0.hasCompleteAnalysis }
        return hairSessions.sorted { $0.sessionDate > $1.sessionDate }.first?.hairAnalysisResults
    }
    
    func getMostRecentEyebrowAnalysis() -> EyebrowAnalysisResult? {
        let eyebrowSessions = analysisSessions.filter { $0.sessionType == .eyebrow && $0.hasCompleteAnalysis }
        return eyebrowSessions.sorted { $0.sessionDate > $1.sessionDate }.first?.eyebrowAnalysisResults
    }
    
    func getMostRecentBeardAnalysis() -> BeardAnalysisResult? {
        let beardSessions = analysisSessions.filter { $0.sessionType == .beard && $0.hasCompleteAnalysis }
        return beardSessions.sorted { $0.sessionDate > $1.sessionDate }.first?.beardAnalysisResults
    }
} 