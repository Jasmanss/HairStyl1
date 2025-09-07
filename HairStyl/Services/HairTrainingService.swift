import Foundation
import UIKit
import SwiftUI

// MARK: - Training Data Models
struct HairTrainingData: Codable {
    let category: HairCategory
    let referenceImages: [String] // Base64 encoded images
    let description: String
    let expectedScore: Int
    let createdAt: Date
    
    init(category: HairCategory, referenceImages: [String], description: String, expectedScore: Int) {
        self.category = category
        self.referenceImages = referenceImages
        self.description = description
        self.expectedScore = expectedScore
        self.createdAt = Date()
    }
}

enum HairCategory: String, CaseIterable, Codable {
    case hairHealth = "Hair Health"
    case hairDensity = "Hair Density"
    case hairlineRecession = "Hairline Recession"
    case crownThinning = "Crown Thinning"
    case hairThickness = "Hair Thickness"
    case scalpCondition = "Scalp Condition"
    case hairType = "Hair Type"
    case porosity = "Porosity"
    
    var description: String {
        switch self {
        case .hairHealth:
            return "Overall hair health, shine, and damage assessment"
        case .hairDensity:
            return "Hair density and scalp visibility"
        case .hairlineRecession:
            return "Hairline recession and temple thinning"
        case .crownThinning:
            return "Crown area thinning and balding"
        case .hairThickness:
            return "Individual hair strand thickness"
        case .scalpCondition:
            return "Scalp health and condition"
        case .hairType:
            return "Hair texture and curl pattern"
        case .porosity:
            return "Hair porosity levels"
        }
    }
    
    var scoreRanges: [(Int, String)] {
        switch self {
        case .hairHealth, .hairDensity, .hairThickness, .scalpCondition:
            return [
                (0, "Poor"),
                (25, "Fair"),
                (50, "Good"),
                (75, "Very Good"),
                (100, "Excellent")
            ]
        case .hairlineRecession, .crownThinning:
            return [
                (0, "None"),
                (25, "Minimal"),
                (50, "Moderate"),
                (75, "Significant"),
                (100, "Severe")
            ]
        case .hairType:
            return [
                (0, "Straight"),
                (25, "Wavy"),
                (50, "Curly"),
                (75, "Coily"),
                (100, "Kinky")
            ]
        case .porosity:
            return [
                (0, "Low"),
                (25, "Medium-Low"),
                (50, "Medium"),
                (75, "Medium-High"),
                (100, "High")
            ]
        }
    }
}

enum BeardCategory: String, CaseIterable, Codable {
    case coverage = "Coverage"
    case texture = "Texture"
    case density = "Density"
    case health = "Health"
    case growthPattern = "Growth Pattern"
    case mustache = "Mustache"
    
    var description: String {
        switch self {
        case .coverage:
            return "Beard coverage area on face"
        case .texture:
            return "Beard hair texture and coarseness"
        case .density:
            return "Beard hair density and thickness"
        case .health:
            return "Overall beard health and condition"
        case .growthPattern:
            return "Beard growth pattern and evenness"
        case .mustache:
            return "Mustache quality and fullness"
        }
    }
}

class HairTrainingService: ObservableObject {
    static let shared = HairTrainingService()
    
    @Published var trainingData: [HairTrainingData] = []
    @Published var isTraining = false
    @Published var trainingProgress: Double = 0.0
    
    private let trainingDataKey = "hairTrainingData"
    
    private init() {
        loadTrainingData()
    }
    
    // MARK: - Training Data Management
    
    func addTrainingData(category: HairCategory, images: [UIImage], description: String, expectedScore: Int) {
        let base64Images = images.compactMap { image -> String? in
            guard let imageData = image.jpegData(compressionQuality: 0.8) else { return nil }
            return imageData.base64EncodedString()
        }
        
        let trainingData = HairTrainingData(
            category: category,
            referenceImages: base64Images,
            description: description,
            expectedScore: expectedScore
        )
        
        self.trainingData.append(trainingData)
        saveTrainingData()
        
        print("✅ Added training data for \(category.rawValue) with \(base64Images.count) images")
    }
    
    func getTrainingData(for category: HairCategory) -> [HairTrainingData] {
        return trainingData.filter { $0.category == category }
    }
    
    func removeTrainingData(_ data: HairTrainingData) {
        trainingData.removeAll { $0.id == data.id }
        saveTrainingData()
    }
    
    // MARK: - Enhanced Analysis with Training Data
    
    func analyzeWithTrainingData(_ images: [UIImage], category: HairCategory) async throws -> AnalysisItem {
        let categoryTrainingData = getTrainingData(for: category)
        
        if categoryTrainingData.isEmpty {
            // Fall back to standard analysis if no training data
            return try await performStandardAnalysis(images, category: category)
        }
        
        // Perform enhanced analysis with training data
        return try await performEnhancedAnalysis(images, category: category, trainingData: categoryTrainingData)
    }
    
    private func performStandardAnalysis(_ images: [UIImage], category: HairCategory) async throws -> AnalysisItem {
        // Use existing OpenAI service for standard analysis
        let result = try await OpenAIService.shared.analyzeHairImages(images)
        
        switch category {
        case .hairHealth:
            return result.hairHealth
        case .hairDensity:
            return result.hairDensity
        case .hairlineRecession:
            return result.hairlineRecession
        case .crownThinning:
            return result.crownThinning
        case .hairThickness:
            return result.hairThickness
        case .scalpCondition:
            return result.scalpCondition
        case .hairType:
            return result.hairType
        case .porosity:
            return result.porosity
        }
    }
    
    private func performEnhancedAnalysis(_ images: [UIImage], category: HairCategory, trainingData: [HairTrainingData]) async throws -> AnalysisItem {
        // Create enhanced prompt with training data
        let trainingPrompt = createTrainingPrompt(category: category, trainingData: trainingData)
        
        // Convert images to base64
        let base64Images = try images.compactMap { image -> String? in
            let maxSize: CGFloat = 768
            let resizedImage = resizeImage(image, to: CGSize(width: maxSize, height: maxSize))
            guard let imageData = resizedImage.jpegData(compressionQuality: 0.8) else { return nil }
            return imageData.base64EncodedString()
        }
        
        // Prepare content with training data
        var content: [[String: Any]] = [
            [
                "type": "text",
                "text": trainingPrompt
            ]
        ]
        
        // Add user images
        for base64Image in base64Images {
            content.append([
                "type": "image_url",
                "image_url": [
                    "url": "data:image/jpeg;base64,\(base64Image)",
                    "detail": "high"
                ]
            ])
        }
        
        // Add reference images from training data
        for trainingItem in trainingData {
            for referenceImage in trainingItem.referenceImages {
                content.append([
                    "type": "image_url",
                    "image_url": [
                        "url": "data:image/jpeg;base64,\(referenceImage)",
                        "detail": "high"
                    ]
                ])
            }
        }
        
        // Make enhanced API request
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                [
                    "role": "user",
                    "content": content
                ]
            ],
            "max_tokens": 2000,
            "temperature": 0.0
        ]
        
        let result = try await OpenAIService.shared.makeOpenAIRequest(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "TrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
        }
        
        return try parseEnhancedAnalysisResponse(content, category: category)
    }
    
    private func createTrainingPrompt(category: HairCategory, trainingData: [HairTrainingData]) -> String {
        var prompt = """
        You are an expert hair analyst with access to reference images for \(category.rawValue) assessment.
        
        I will provide you with:
        1. User images to analyze
        2. Reference images with known scores and descriptions
        
        Reference Data:
        """
        
        for (index, trainingItem) in trainingData.enumerated() {
            prompt += """
            
            Reference \(index + 1):
            - Score: \(trainingItem.expectedScore)%
            - Description: \(trainingItem.description)
            - Images: \(trainingItem.referenceImages.count) reference photos
            """
        }
        
        prompt += """
        
        Please analyze the user's images by comparing them to the reference images.
        Consider the visual similarities and differences to provide an accurate assessment.
        
        Respond with a JSON object in this format:
        {
            "value": "score_or_label",
            "insight": "detailed_analysis_comparing_to_reference_images"
        }
        
        For score-based categories, provide a percentage (0-100).
        For label-based categories, provide the appropriate label.
        """
        
        return prompt
    }
    
    private func parseEnhancedAnalysisResponse(_ response: String, category: HairCategory) throws -> AnalysisItem {
        // Extract JSON from response
        let jsonStart = response.firstIndex(of: "{")
        let jsonEnd = response.lastIndex(of: "}")
        
        guard let start = jsonStart, let end = jsonEnd else {
            throw NSError(domain: "TrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "No JSON found in response"])
        }
        
        let jsonString = String(response[start...end])
        
        guard let data = jsonString.data(using: .utf8),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NSError(domain: "TrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON format"])
        }
        
        return try AnalysisItem(from: json, isLabel: category == .hairType || category == .porosity, fallback: getFallbackForCategory(category))
    }
    
    private func getFallbackForCategory(_ category: HairCategory) -> (String, String) {
        switch category {
        case .hairType:
            return ("Straight", "Unable to determine hair type")
        case .porosity:
            return ("Medium", "Unable to determine porosity")
        case .hairHealth:
            return ("70", "Good overall health")
        case .hairDensity:
            return ("65", "Moderate density")
        case .hairlineRecession:
            return ("10", "Minimal recession")
        case .crownThinning:
            return ("5", "No significant thinning")
        case .hairThickness:
            return ("60", "Medium thickness")
        case .scalpCondition:
            return ("75", "Healthy scalp")
        }
    }
    
    // MARK: - Training UI Helpers
    
    func getScoreDescription(for score: Int, category: HairCategory) -> String {
        let ranges = category.scoreRanges
        for (rangeScore, description) in ranges.reversed() {
            if score >= rangeScore {
                return description
            }
        }
        return ranges.first?.1 ?? "Unknown"
    }
    
    func getTrainingStats() -> [HairCategory: Int] {
        var stats: [HairCategory: Int] = [:]
        for category in HairCategory.allCases {
            stats[category] = getTrainingData(for: category).count
        }
        return stats
    }
    
    // MARK: - Persistence
    
    private func saveTrainingData() {
        let encoder = JSONEncoder()
        do {
            let data = try encoder.encode(trainingData)
            UserDefaults.standard.set(data, forKey: trainingDataKey)
            print("💾 Training data saved successfully")
        } catch {
            print("❌ Failed to save training data: \(error)")
        }
    }
    
    private func loadTrainingData() {
        guard let data = UserDefaults.standard.data(forKey: trainingDataKey) else {
            print("📭 No stored training data found")
            return
        }
        
        do {
            let decoder = JSONDecoder()
            trainingData = try decoder.decode([HairTrainingData].self, from: data)
            print("📱 Loaded \(trainingData.count) training data items")
        } catch {
            print("❌ Failed to load training data: \(error)")
        }
    }
    
    // MARK: - Utility Methods
    
    private func resizeImage(_ image: UIImage, to size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

// MARK: - Extensions for Training Data
extension HairTrainingData: Identifiable {
    var id: String {
        return "\(category.rawValue)-\(createdAt.timeIntervalSince1970)"
    }
} 