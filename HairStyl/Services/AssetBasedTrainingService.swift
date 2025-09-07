import Foundation
import UIKit
import SwiftUI

// MARK: - Asset-Based Training Models
struct AssetTrainingData: Codable {
    let category: HairCategory
    let assetName: String
    let expectedScore: Int
    let description: String
    
    init(category: HairCategory, assetName: String, expectedScore: Int, description: String) {
        self.category = category
        self.assetName = assetName
        self.expectedScore = expectedScore
        self.description = description
    }
}

// MARK: - Beard Training Data
struct BeardTrainingData: Codable {
    let category: BeardCategory
    let assetName: String
    let expectedScore: Int
    let description: String
    
    init(category: BeardCategory, assetName: String, expectedScore: Int, description: String) {
        self.category = category
        self.assetName = assetName
        self.expectedScore = expectedScore
        self.description = description
    }
}

class AssetBasedTrainingService: ObservableObject {
    static let shared = AssetBasedTrainingService()
    
    // Pre-defined training data using assets
    private let trainingAssets: [AssetTrainingData] = [
        // Hair Health Examples
        AssetTrainingData(category: .hairHealth, assetName: "hair_health_excellent", expectedScore: 95, description: "Excellent hair health with high shine, no damage, smooth texture"),
        AssetTrainingData(category: .hairHealth, assetName: "hair_health_good", expectedScore: 75, description: "Good hair health with moderate shine, minimal damage"),
        AssetTrainingData(category: .hairHealth, assetName: "hair_health_fair", expectedScore: 50, description: "Fair hair health with some damage, limited shine"),
        AssetTrainingData(category: .hairHealth, assetName: "hair_health_poor", expectedScore: 25, description: "Poor hair health with visible damage, dryness, split ends"),
        
        // Hair Density Examples
        AssetTrainingData(category: .hairDensity, assetName: "hair_density_excellent", expectedScore: 90, description: "Excellent hair density with thick coverage, no scalp visible"),
        AssetTrainingData(category: .hairDensity, assetName: "hair_density_good", expectedScore: 70, description: "Good hair density with moderate coverage, minimal scalp visibility"),
        AssetTrainingData(category: .hairDensity, assetName: "hair_density_fair", expectedScore: 45, description: "Fair hair density with some thinning, scalp partially visible"),
        AssetTrainingData(category: .hairDensity, assetName: "hair_density_poor", expectedScore: 20, description: "Poor hair density with significant thinning, scalp clearly visible"),
        
        // Hairline Recession Examples (LOWER percentages = BETTER health)
        AssetTrainingData(category: .hairlineRecession, assetName: "hairline_none", expectedScore: 5, description: "No hairline recession, full hairline present, no temple or frontal thinning, healthy hairline"),
        AssetTrainingData(category: .hairlineRecession, assetName: "hairline_minimal", expectedScore: 25, description: "Minimal hairline recession, slight temple thinning, minor recession at temples"),
        AssetTrainingData(category: .hairlineRecession, assetName: "hairline_moderate", expectedScore: 60, description: "Moderate hairline recession, noticeable temple thinning, clear recession at temples and frontal area"),
        AssetTrainingData(category: .hairlineRecession, assetName: "hairline_severe", expectedScore: 85, description: "Severe hairline recession, significant temple and frontal thinning, major recession visible"),
        
        // Crown Thinning Examples (LOWER percentages = BETTER health)
        AssetTrainingData(category: .crownThinning, assetName: "crown_none", expectedScore: 5, description: "No crown thinning, full coverage on crown, healthy crown area"),
        AssetTrainingData(category: .crownThinning, assetName: "crown_minimal", expectedScore: 25, description: "Minimal crown thinning, slight thinning at crown, minor scalp visibility"),
        AssetTrainingData(category: .crownThinning, assetName: "crown_moderate", expectedScore: 60, description: "Moderate crown thinning, noticeable thinning at crown, clear scalp visibility"),
        AssetTrainingData(category: .crownThinning, assetName: "crown_severe", expectedScore: 85, description: "Severe crown thinning, significant thinning at crown, major scalp visibility"),
        
        // Hair Thickness Examples
        AssetTrainingData(category: .hairThickness, assetName: "hair_thickness_excellent", expectedScore: 90, description: "Excellent hair thickness with thick individual strands"),
        AssetTrainingData(category: .hairThickness, assetName: "hair_thickness_good", expectedScore: 70, description: "Good hair thickness with medium-thick individual strands"),
        AssetTrainingData(category: .hairThickness, assetName: "hair_thickness_fair", expectedScore: 45, description: "Fair hair thickness with medium individual strands"),
        AssetTrainingData(category: .hairThickness, assetName: "hair_thickness_poor", expectedScore: 20, description: "Poor hair thickness with thin individual strands"),
        
        // Scalp Condition Examples
        AssetTrainingData(category: .scalpCondition, assetName: "scale_excellent", expectedScore: 95, description: "Excellent scalp condition, healthy appearance, no issues"),
        AssetTrainingData(category: .scalpCondition, assetName: "scalp_good", expectedScore: 75, description: "Good scalp condition, generally healthy with minor issues"),
        AssetTrainingData(category: .scalpCondition, assetName: "scalp_fair", expectedScore: 50, description: "Fair scalp condition, some visible issues or dryness"),
        AssetTrainingData(category: .scalpCondition, assetName: "scalp_poor", expectedScore: 25, description: "Poor scalp condition, visible issues, dryness, or irritation"),
        
        // Hair Type Examples (Using Simplified 5-Category System)
        AssetTrainingData(category: .hairType, assetName: "hair_type_straight", expectedScore: 0, description: "Straight hair with absolutely NO curl pattern, completely straight from root to tip, no waves, bends, or curves whatsoever, Type 1 equivalent"),
        AssetTrainingData(category: .hairType, assetName: "hair_type_wavy", expectedScore: 25, description: "Wavy hair with loose S-shaped waves, minimal curl definition, mostly straight with gentle waves, no distinct ringlets or curls, Type 2 equivalent"),
        AssetTrainingData(category: .hairType, assetName: "hair_type_curly", expectedScore: 50, description: "Curly hair with clearly defined spiral curls, distinct ringlets or spirals, obvious curl formation that is not just waves, Type 3 equivalent"),
        AssetTrainingData(category: .hairType, assetName: "hair_type_coily", expectedScore: 75, description: "Coily hair with tight, spring-like coils, very defined curl pattern, tight spiral coils, Type 4A-4B equivalent"),
        AssetTrainingData(category: .hairType, assetName: "hair_type_kinky", expectedScore: 100, description: "Kinky hair with very tight, zigzag pattern, extremely defined texture, tightest curl pattern, Type 4C equivalent"),
        
        // Porosity Examples
        AssetTrainingData(category: .porosity, assetName: "porosity_low", expectedScore: 0, description: "Low porosity hair that resists moisture absorption"),
        AssetTrainingData(category: .porosity, assetName: "porosity_medium_low", expectedScore: 25, description: "Medium-low porosity hair with moderate moisture absorption"),
        AssetTrainingData(category: .porosity, assetName: "porosity_medium", expectedScore: 50, description: "Medium porosity hair with balanced moisture absorption"),
        AssetTrainingData(category: .porosity, assetName: "porosity_medium_high", expectedScore: 75, description: "Medium-high porosity hair with good moisture absorption"),
        AssetTrainingData(category: .porosity, assetName: "porosity_high", expectedScore: 100, description: "High porosity hair that absorbs moisture quickly")
    ]
    
    // Pre-defined beard training data using assets
    private let beardTrainingAssets: [BeardTrainingData] = [
        // Beard Type Examples
        BeardTrainingData(category: .coverage, assetName: "beard_type_full", expectedScore: 95, description: "Full connecting beard with excellent coverage"),
        BeardTrainingData(category: .coverage, assetName: "beard_type_patchy", expectedScore: 45, description: "Patchy beard with moderate coverage"),
        BeardTrainingData(category: .coverage, assetName: "beard_type_stubble", expectedScore: 25, description: "Stubble with minimal coverage"),
        
        // Beard Texture Examples
        BeardTrainingData(category: .texture, assetName: "beard_type_full", expectedScore: 75, description: "Coarse beard texture"),
        BeardTrainingData(category: .texture, assetName: "beard_type_patchy", expectedScore: 50, description: "Medium beard texture"),
        BeardTrainingData(category: .texture, assetName: "beard_type_stubble", expectedScore: 25, description: "Fine beard texture"),
        
        // Beard Density Examples
        BeardTrainingData(category: .density, assetName: "beard_type_full", expectedScore: 90, description: "Dense beard with thick hair"),
        BeardTrainingData(category: .density, assetName: "beard_type_patchy", expectedScore: 50, description: "Moderate beard density"),
        BeardTrainingData(category: .density, assetName: "beard_type_stubble", expectedScore: 30, description: "Low beard density"),
        
        // Beard Health Examples
        BeardTrainingData(category: .health, assetName: "beard_type_full", expectedScore: 85, description: "Healthy beard with good condition"),
        BeardTrainingData(category: .health, assetName: "beard_type_patchy", expectedScore: 60, description: "Fair beard health"),
        BeardTrainingData(category: .health, assetName: "beard_type_stubble", expectedScore: 70, description: "Good beard health for short length"),
        
        // Mustache Examples
        BeardTrainingData(category: .mustache, assetName: "beard_icon_mustache", expectedScore: 90, description: "Full mustache only"),
        BeardTrainingData(category: .mustache, assetName: "beard_icon_goatee", expectedScore: 75, description: "Mustache with goatee"),
        BeardTrainingData(category: .mustache, assetName: "beard_icon_full", expectedScore: 85, description: "Full beard with mustache"),
        BeardTrainingData(category: .mustache, assetName: "beard_icon_sideburns", expectedScore: 20, description: "Sideburns with minimal mustache")
    ]
    
    private init() {
        validateTrainingAssets()
    }
    
    // MARK: - Asset Management
    
    func getTrainingAssets(for category: HairCategory) -> [AssetTrainingData] {
        let assets = trainingAssets.filter { $0.category == category }
        return assets
    }
    
    func getBeardTrainingAssets(for category: BeardCategory) -> [BeardTrainingData] {
        let assets = beardTrainingAssets.filter { $0.category == category }
        return assets
    }
    
    func getAssetImage(named assetName: String) -> UIImage? {
        let image = UIImage(named: assetName)
        return image
    }
    
    func getAllTrainingAssets() -> [AssetTrainingData] {
        return trainingAssets
    }
    
    func getAllBeardTrainingAssets() -> [BeardTrainingData] {
        return beardTrainingAssets
    }
    
    // MARK: - Enhanced Analysis with Asset Training
    
    func analyzeWithAssetTraining(_ images: [UIImage], category: HairCategory) async throws -> AnalysisItem {
        let categoryAssets = getTrainingAssets(for: category)
        
        if categoryAssets.isEmpty {
            // Fall back to standard analysis if no training assets
            return try await performStandardAnalysis(images, category: category)
        }
        
        // Check if we have stored image summaries for this user
        if let storedSummaries = getStoredImageSummaries() {
            print("📋 Using stored image summaries for analysis")
            return try await performAnalysisWithStoredSummaries(storedSummaries, category: category, trainingAssets: categoryAssets)
        } else {
            print("🖼️ First-time analysis - processing and storing image summaries")
            // First time: process images and store summaries
            let summaries = try await processAndStoreImageSummaries(images)
            return try await performAnalysisWithStoredSummaries(summaries, category: category, trainingAssets: categoryAssets)
        }
    }
    
    func analyzeMultipleCategories(_ images: [UIImage], categories: [HairCategory]) async throws -> (AnalysisItem, AnalysisItem) {
        guard categories.count == 2 else {
            throw NSError(domain: "AssetTrainingError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Expected exactly 2 categories for batch analysis"])
        }
        
        let category1 = categories[0]
        let category2 = categories[1]
        
        // Get training assets for both categories
        let assets1 = getTrainingAssets(for: category1)
        let assets2 = getTrainingAssets(for: category2)
        
        if assets1.isEmpty || assets2.isEmpty {
            // Fall back to individual standard analysis
            let result1 = try await performStandardAnalysis(images, category: category1)
            let result2 = try await performStandardAnalysis(images, category: category2)
            return (result1, result2)
        }
        
        // Check if we have stored image summaries
        if let storedSummaries = getStoredImageSummaries() {
            return try await performBatchAnalysisWithStoredSummaries(storedSummaries, category1: category1, category2: category2, assets1: assets1, assets2: assets2)
        } else {
            // First time: process images and store summaries
            let summaries = try await processAndStoreImageSummaries(images)
            return try await performBatchAnalysisWithStoredSummaries(summaries, category1: category1, category2: category2, assets1: assets1, assets2: assets2)
        }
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
    
    private func performAssetEnhancedAnalysis(_ images: [UIImage], category: HairCategory, trainingAssets: [AssetTrainingData]) async throws -> AnalysisItem {
        print("🤖 Starting asset-enhanced analysis for \(category.rawValue)")
        print("📊 Using \(trainingAssets.count) training assets")
        
        // Create enhanced prompt with asset training data
        let trainingPrompt = createAssetTrainingPrompt(category: category, trainingAssets: trainingAssets)
        
        // Convert user images to base64
        let base64Images = try images.compactMap { image -> String? in
            let maxSize: CGFloat = 384 // Reduced from 512 to minimize payload even further
            let resizedImage = resizeImage(image, to: CGSize(width: maxSize, height: maxSize))
            guard let imageData = resizedImage.jpegData(compressionQuality: 0.5) else { return nil } // Reduced quality from 0.6 to 0.5
            return imageData.base64EncodedString()
        }
        
        print("📸 User images processed: \(base64Images.count)")
        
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
        
        // Add reference images from assets (limit to 2 per category to reduce payload)
        var loadedAssets = 0
        let maxAssetsPerCategory = 1 // Limit to 1 asset per category to reduce payload size
        
        // Group assets by category and take only the first 2 from each category
        let assetsByCategory = Dictionary(grouping: trainingAssets) { $0.category }
        let limitedAssets = assetsByCategory.values.flatMap { assets in
            Array(assets.prefix(maxAssetsPerCategory))
        }
        
        for trainingAsset in limitedAssets {
            if let assetImage = getAssetImage(named: trainingAsset.assetName),
               let imageData = assetImage.jpegData(compressionQuality: 0.5) { // Reduced quality from 0.6 to 0.5
                let base64Asset = imageData.base64EncodedString()
                content.append([
                    "type": "image_url",
                    "image_url": [
                        "url": "data:image/jpeg;base64,\(base64Asset)",
                        "detail": "high"
                    ]
                ])
                loadedAssets += 1
                print("✅ Added training asset: \(trainingAsset.assetName) (\(trainingAsset.expectedScore)%)")
            } else {
                print("❌ Failed to add training asset: \(trainingAsset.assetName)")
            }
        }
        
        print("🎯 Total content items: \(content.count) (User: \(base64Images.count), Training: \(loadedAssets))")
        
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
        
        print("🚀 Making enhanced API request with \(content.count) content items...")
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "AssetTrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
        }
        
        print("✅ Enhanced analysis completed for \(category.rawValue)")
        return try parseAssetEnhancedAnalysisResponse(content, category: category)
    }
    
    private func createAssetTrainingPrompt(category: HairCategory, trainingAssets: [AssetTrainingData]) -> String {
        var prompt = """
        You are an expert hair analyst with access to reference images for \(category.rawValue) assessment.
        
        I will provide you with:
        1. User images to analyze
        2. Reference images with known scores and descriptions
        
        Reference Data:
        """
        
        for (index, trainingAsset) in trainingAssets.enumerated() {
            prompt += """
            
            Reference \(index + 1):
            - Score: \(trainingAsset.expectedScore)%
            - Description: \(trainingAsset.description)
            - Asset: \(trainingAsset.assetName)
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
        
        For score-based categories (Hair Health, Hair Density, Hairline Recession, Crown Thinning, Hair Thickness, Scalp Condition), provide a percentage (0-100).
        For label-based categories (Hair Type, Porosity), provide the appropriate text label (e.g., "Straight", "Wavy", "Curly", "Coily", "Kinky" for Hair Type; "Low", "Medium", "High" for Porosity).
        """
        
        return prompt
    }
    
    private func parseAssetEnhancedAnalysisResponse(_ response: String, category: HairCategory) throws -> AnalysisItem {
        // Extract JSON from response
        let jsonStart = response.firstIndex(of: "{")
        let jsonEnd = response.lastIndex(of: "}")
        
        guard let start = jsonStart, let end = jsonEnd else {
            throw NSError(domain: "AssetTrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "No JSON found in response"])
        }
        
        let jsonString = String(response[start...end])
        
        guard let data = jsonString.data(using: .utf8),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NSError(domain: "AssetTrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON format"])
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
    
    private func performBatchAssetEnhancedAnalysis(_ images: [UIImage], category1: HairCategory, category2: HairCategory, assets1: [AssetTrainingData], assets2: [AssetTrainingData]) async throws -> (AnalysisItem, AnalysisItem) {
        print("🤖 Starting batch asset-enhanced analysis for \(category1.rawValue) and \(category2.rawValue)")
        print("📊 Using \(assets1.count) training assets for \(category1.rawValue) and \(assets2.count) for \(category2.rawValue)")
        
        // Create enhanced prompt with both categories
        let trainingPrompt = createBatchAssetTrainingPrompt(category1: category1, category2: category2, assets1: assets1, assets2: assets2)
        
        // Convert user images to base64
        let base64Images = try images.compactMap { image -> String? in
            let maxSize: CGFloat = 384 // Reduced from 512 to minimize payload even further
            let resizedImage = resizeImage(image, to: CGSize(width: maxSize, height: maxSize))
            guard let imageData = resizedImage.jpegData(compressionQuality: 0.5) else { return nil } // Reduced quality from 0.6 to 0.5
            return imageData.base64EncodedString()
        }
        
        print("📸 User images processed: \(base64Images.count)")
        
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
        
        // Add reference images from assets (limit to 1 per category to reduce payload)
        var loadedAssets = 0
        let maxAssetsPerCategory = 1 // Limit to 1 asset per category to reduce payload size
        
        // Group assets by category and take only the first 1 from each category
        let assetsByCategory1 = Dictionary(grouping: assets1) { $0.category }
        let assetsByCategory2 = Dictionary(grouping: assets2) { $0.category }
        let limitedAssets1 = assetsByCategory1.values.flatMap { assets in
            Array(assets.prefix(maxAssetsPerCategory))
        }
        let limitedAssets2 = assetsByCategory2.values.flatMap { assets in
            Array(assets.prefix(maxAssetsPerCategory))
        }
        
        // Add assets from both categories
        for trainingAsset in limitedAssets1 + limitedAssets2 {
            if let assetImage = getAssetImage(named: trainingAsset.assetName),
               let imageData = assetImage.jpegData(compressionQuality: 0.5) { // Reduced quality from 0.6 to 0.5
                let base64Asset = imageData.base64EncodedString()
                content.append([
                    "type": "image_url",
                    "image_url": [
                        "url": "data:image/jpeg;base64,\(base64Asset)",
                        "detail": "high"
                    ]
                ])
                loadedAssets += 1
                print("✅ Added training asset: \(trainingAsset.assetName) (\(trainingAsset.expectedScore)%)")
            } else {
                print("❌ Failed to add training asset: \(trainingAsset.assetName)")
            }
        }
        
        print("🎯 Total content items: \(content.count) (User: \(base64Images.count), Training: \(loadedAssets))")
        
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
        
        print("🚀 Making batch enhanced API request with \(content.count) content items...")
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "AssetTrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
        }
        
        print("✅ Batch enhanced analysis completed for \(category1.rawValue) and \(category2.rawValue)")
        return try parseBatchAssetEnhancedAnalysisResponse(content, category1: category1, category2: category2)
    }
    
    private func createBatchAssetTrainingPrompt(category1: HairCategory, category2: HairCategory, assets1: [AssetTrainingData], assets2: [AssetTrainingData]) -> String {
        var prompt = """
        You are an expert hair analyst with access to reference images for \(category1.rawValue) and \(category2.rawValue) assessment.
        
        I will provide you with:
        1. User images to analyze
        2. Reference images for both categories with known scores and descriptions.
        
        Reference Data:
        """
        
        // Add reference images for category1
        prompt += """
        \(category1.rawValue) Reference Data:
        """
        for (index, trainingAsset) in assets1.enumerated() {
            prompt += """
            
            Reference \(index + 1):
            - Score: \(trainingAsset.expectedScore)%
            - Description: \(trainingAsset.description)
            - Asset: \(trainingAsset.assetName)
            """
        }
        
        // Add reference images for category2
        prompt += """
        
        \(category2.rawValue) Reference Data:
        """
        for (index, trainingAsset) in assets2.enumerated() {
            prompt += """
            
            Reference \(index + 1):
            - Score: \(trainingAsset.expectedScore)%
            - Description: \(trainingAsset.description)
            - Asset: \(trainingAsset.assetName)
            """
        }
        
        prompt += """
        
        Please analyze the user's images by comparing them to the reference images for both categories.
        Consider the visual similarities and differences to provide an accurate assessment.
        
        Respond with a JSON object in this format:
        {
            "value": "score_or_label",
            "insight": "detailed_analysis_comparing_to_reference_images"
        }
        
        For score-based categories (Hair Health, Hair Density, Hairline Recession, Crown Thinning, Hair Thickness, Scalp Condition), provide a percentage (0-100).
        For label-based categories (Hair Type, Porosity), provide the appropriate text label (e.g., "Straight", "Wavy", "Curly", "Coily", "Kinky" for Hair Type; "Low", "Medium", "High" for Porosity).
        """
        
        return prompt
    }
    
    private func parseBatchAssetEnhancedAnalysisResponse(_ response: String, category1: HairCategory, category2: HairCategory) throws -> (AnalysisItem, AnalysisItem) {
        // Extract JSON from response
        let jsonStart = response.firstIndex(of: "{")
        let jsonEnd = response.lastIndex(of: "}")
        
        guard let start = jsonStart, let end = jsonEnd else {
            throw NSError(domain: "AssetTrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "No JSON found in response"])
        }
        
        let jsonString = String(response[start...end])
        
        guard let data = jsonString.data(using: .utf8),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NSError(domain: "AssetTrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON format"])
        }
        
        // Parse separate results for each category
        let category1Key = category1.rawValue.lowercased().replacingOccurrences(of: " ", with: "_")
        let category2Key = category2.rawValue.lowercased().replacingOccurrences(of: " ", with: "_")
        
        guard let category1Data = json[category1Key] as? [String: Any],
              let category2Data = json[category2Key] as? [String: Any] else {
            throw NSError(domain: "AssetTrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Missing category data in batch response"])
        }
        
        let result1 = try AnalysisItem(from: category1Data, isLabel: category1 == .hairType || category1 == .porosity, fallback: getFallbackForCategory(category1))
        let result2 = try AnalysisItem(from: category2Data, isLabel: category2 == .hairType || category2 == .porosity, fallback: getFallbackForCategory(category2))
        return (result1, result2)
    }
    
    // MARK: - Analysis with Stored Summaries
    
    private func performAnalysisWithStoredSummaries(_ summaries: [String], category: HairCategory, trainingAssets: [AssetTrainingData]) async throws -> AnalysisItem {
        print("🤖 Performing analysis using stored image summaries for \(category.rawValue)")
        print("📊 Using \(trainingAssets.count) training assets")
        
        // Create enhanced prompt with stored summaries and training data
        let trainingPrompt = createSummaryBasedPrompt(category: category, summaries: summaries, trainingAssets: trainingAssets)
        
        // Prepare content with training data (no images, just summaries)
        var content: [[String: Any]] = [
            [
                "type": "text",
                "text": trainingPrompt
            ]
        ]
        
        // Add reference images from assets (limit to 1 per category to reduce payload)
        var loadedAssets = 0
        let maxAssetsPerCategory = 1 // Limit to 1 asset per category to reduce payload size
        
        // Group assets by category and take only the first 1 from each category
        let assetsByCategory = Dictionary(grouping: trainingAssets) { $0.category }
        let limitedAssets = assetsByCategory.values.flatMap { assets in
            Array(assets.prefix(maxAssetsPerCategory))
        }
        
        for trainingAsset in limitedAssets {
            if let assetImage = getAssetImage(named: trainingAsset.assetName),
               let imageData = assetImage.jpegData(compressionQuality: 0.5) {
                let base64Asset = imageData.base64EncodedString()
                content.append([
                    "type": "image_url",
                    "image_url": [
                        "url": "data:image/jpeg;base64,\(base64Asset)",
                        "detail": "high"
                    ]
                ])
                loadedAssets += 1
                print("✅ Added training asset: \(trainingAsset.assetName) (\(trainingAsset.expectedScore)%)")
            } else {
                print("❌ Failed to add training asset: \(trainingAsset.assetName)")
            }
        }
        
        print("🎯 Total content items: \(content.count) (Summaries: \(summaries.count), Training: \(loadedAssets))")
        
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
        
        print("🚀 Making summary-based API request with \(content.count) content items...")
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "AssetTrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
        }
        
        print("✅ Summary-based analysis completed for \(category.rawValue)")
        return try parseAssetEnhancedAnalysisResponse(content, category: category)
    }
    
    private func performBatchAnalysisWithStoredSummaries(_ summaries: [String], category1: HairCategory, category2: HairCategory, assets1: [AssetTrainingData], assets2: [AssetTrainingData]) async throws -> (AnalysisItem, AnalysisItem) {
        // Create enhanced prompt with stored summaries and training data for both categories
        let trainingPrompt = createBatchSummaryBasedPrompt(category1: category1, category2: category2, summaries: summaries, assets1: assets1, assets2: assets2)
        
        // Prepare content with training data (no images, just summaries)
        var content: [[String: Any]] = [
            [
                "type": "text",
                "text": trainingPrompt
            ]
        ]
        
        // Add reference images from assets (limit to 1 per category to reduce payload)
        var loadedAssets = 0
        let maxAssetsPerCategory = 1 // Limit to 1 asset per category to reduce payload size
        
        // Group assets by category and take only the first 1 from each category
        let assetsByCategory1 = Dictionary(grouping: assets1) { $0.category }
        let assetsByCategory2 = Dictionary(grouping: assets2) { $0.category }
        let limitedAssets1 = assetsByCategory1.values.flatMap { assets in
            Array(assets.prefix(maxAssetsPerCategory))
        }
        let limitedAssets2 = assetsByCategory2.values.flatMap { assets in
            Array(assets.prefix(maxAssetsPerCategory))
        }
        
        // Add assets from both categories
        for trainingAsset in limitedAssets1 + limitedAssets2 {
            if let assetImage = getAssetImage(named: trainingAsset.assetName),
               let imageData = assetImage.jpegData(compressionQuality: 0.5) {
                let base64Asset = imageData.base64EncodedString()
                content.append([
                    "type": "image_url",
                    "image_url": [
                        "url": "data:image/jpeg;base64,\(base64Asset)",
                        "detail": "high"
                    ]
                ])
                loadedAssets += 1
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
        
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "AssetTrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
        }
        
        return try parseBatchAssetEnhancedAnalysisResponse(content, category1: category1, category2: category2)
    }
    
    private func createSummaryBasedPrompt(category: HairCategory, summaries: [String], trainingAssets: [AssetTrainingData]) -> String {
        var prompt = """
        You are an expert hair analyst with access to reference images for \(category.rawValue) assessment.
        
        I will provide you with:
        1. User images to analyze (via stored summaries)
        2. Reference images with known scores and descriptions
        
        User Image Summaries:
        """
        
        // Add stored image summaries
        for summary in summaries {
            prompt += """
            
        \(summary)
        """
        }
        
        prompt += """
        
        Reference Data:
        """
        
        for (index, trainingAsset) in trainingAssets.enumerated() {
            prompt += """
            
            Reference \(index + 1):
            - Score: \(trainingAsset.expectedScore)%
            - Description: \(trainingAsset.description)
            - Asset: \(trainingAsset.assetName)
            """
        }
        
        prompt += """
        
        Please analyze the user's images (described above) by comparing them to the reference images.
        Consider the visual similarities and differences to provide an accurate assessment.
        
        Respond with a JSON object in this format:
        {
            "value": "score_or_label",
            "insight": "detailed_analysis_comparing_to_reference_images"
        }
        
        For score-based categories (Hair Health, Hair Density, Hairline Recession, Crown Thinning, Hair Thickness, Scalp Condition), provide a percentage (0-100).
        For label-based categories (Hair Type, Porosity), provide the appropriate text label (e.g., "Straight", "Wavy", "Curly", "Coily", "Kinky" for Hair Type; "Low", "Medium", "High" for Porosity).
        """
        
        return prompt
    }
    
    private func createBatchSummaryBasedPrompt(category1: HairCategory, category2: HairCategory, summaries: [String], assets1: [AssetTrainingData], assets2: [AssetTrainingData]) -> String {
        var prompt = """
        You are an expert hair analyst with access to reference images for \(category1.rawValue) and \(category2.rawValue) assessment.
        
        I will provide you with:
        1. User images to analyze (via stored summaries)
        2. Reference images for both categories with known scores and descriptions.
        
        User Image Summaries:
        """
        
        // Add stored image summaries
        for summary in summaries {
            prompt += """
            
        \(summary)
        """
        }
        
        prompt += """
        
        Reference Data:
        """
        
        // Add reference images for category1
        prompt += """
        \(category1.rawValue) Reference Data:
        """
        for (index, trainingAsset) in assets1.enumerated() {
            prompt += """
            
            Reference \(index + 1):
            - Score: \(trainingAsset.expectedScore)%
            - Description: \(trainingAsset.description)
            - Asset: \(trainingAsset.assetName)
            """
        }
        
        // Add reference images for category2
        prompt += """
        
        \(category2.rawValue) Reference Data:
        """
        for (index, trainingAsset) in assets2.enumerated() {
            prompt += """
            
            Reference \(index + 1):
            - Score: \(trainingAsset.expectedScore)%
            - Description: \(trainingAsset.description)
            - Asset: \(trainingAsset.assetName)
            """
        }
        
        prompt += """
        
        Please analyze the user's images (described above) by comparing them to the reference images for both categories.
        Consider the visual similarities and differences to provide an accurate assessment.
        
        Respond with a JSON object in this format:
        {
            "\(category1.rawValue.lowercased().replacingOccurrences(of: " ", with: "_"))": {"value": "score_or_label", "insight": "detailed_analysis_for_\(category1.rawValue)"},
            "\(category2.rawValue.lowercased().replacingOccurrences(of: " ", with: "_"))": {"value": "score_or_label", "insight": "detailed_analysis_for_\(category2.rawValue)"}
        }
        
        For score-based categories (Hair Health, Hair Density, Hairline Recession, Crown Thinning, Hair Thickness, Scalp Condition), provide a percentage (0-100).
        For label-based categories (Hair Type, Porosity), provide the appropriate text label (e.g., "Straight", "Wavy", "Curly", "Coily", "Kinky" for Hair Type; "Low", "Medium", "High" for Porosity).
        """
        
        return prompt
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
            stats[category] = getTrainingAssets(for: category).count
        }
        return stats
    }
    
    // MARK: - Asset Validation
    
    private func validateTrainingAssets() {
        var loadedCount = 0
        var missingCount = 0
        
        for asset in trainingAssets {
            if getAssetImage(named: asset.assetName) != nil {
                loadedCount += 1
            } else {
                missingCount += 1
            }
        }
        
        print("📊 Training assets: \(loadedCount) loaded, \(missingCount) missing")
    }
    
    func getAvailableAssets() -> [String] {
        return trainingAssets.compactMap { trainingAsset in
            if getAssetImage(named: trainingAsset.assetName) != nil {
                return trainingAsset.assetName
            }
            return nil
        }
    }
    
    func validateAssets() -> [String] {
        return trainingAssets.compactMap { trainingAsset in
            if getAssetImage(named: trainingAsset.assetName) == nil {
                return trainingAsset.assetName
            }
            return nil
        }
    }
    
    // MARK: - Utility Methods
    
    private func resizeImage(_ image: UIImage, to size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
    
    // MARK: - Image Summary Processing
    
    private func processAndStoreImageSummaries(_ images: [UIImage]) async throws -> [String] {
        print("🖼️ Processing \(images.count) images to create summaries...")
        
        // Convert images to base64 (smaller size for summary generation)
        let base64Images = try images.compactMap { image -> String? in
            let maxSize: CGFloat = 256 // Even smaller for summary generation
            let resizedImage = resizeImage(image, to: CGSize(width: maxSize, height: maxSize))
            guard let imageData = resizedImage.jpegData(compressionQuality: 0.4) else { return nil }
            return imageData.base64EncodedString()
        }
        
        // Create content for summary generation
        var content: [[String: Any]] = [
            [
                "type": "text",
                "text": """
                Analyze these hair images and provide a brief, detailed summary of each image.
                Focus on:
                - Hair texture and curl pattern
                - Hair density and thickness
                - Scalp visibility and condition
                - Any signs of damage, thinning, or issues
                - Overall hair health and shine
                
                Provide a concise but detailed summary for each image in this format:
                "Image 1: [detailed description]"
                "Image 2: [detailed description]"
                etc.
                
                Be specific about hair characteristics that would be relevant for hair analysis.
                """
            ]
        ]
        
        // Add images
        for base64Image in base64Images {
            content.append([
                "type": "image_url",
                "image_url": [
                    "url": "data:image/jpeg;base64,\(base64Image)",
                    "detail": "low"
                ]
            ])
        }
        
        // Make API request for summary generation
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                [
                    "role": "user",
                    "content": content
                ]
            ],
            "max_tokens": 1000,
            "temperature": 0.0
        ]
        
        print("🚀 Generating image summaries...")
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "AssetTrainingError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
        }
        
        // Parse summaries
        let summaries = parseImageSummaries(content)
        print("✅ Generated \(summaries.count) image summaries")
        
        // Store summaries
        storeImageSummaries(summaries)
        
        return summaries
    }
    
    private func parseImageSummaries(_ response: String) -> [String] {
        let lines = response.components(separatedBy: .newlines)
        return lines.compactMap { line in
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.hasPrefix("Image") && trimmed.contains(":") {
                return trimmed
            }
            return nil
        }
    }
    
    private func storeImageSummaries(_ summaries: [String]) {
        let encoder = JSONEncoder()
        if let data = try? encoder.encode(summaries) {
            UserDefaults.standard.set(data, forKey: "hairImageSummaries")
            UserDefaults.standard.set(Date(), forKey: "hairImageSummariesDate")
            print("💾 Stored \(summaries.count) image summaries")
        }
    }
    
    func getStoredImageSummaries() -> [String]? {
        guard let data = UserDefaults.standard.data(forKey: "hairImageSummaries") else {
            return nil
        }
        
        let decoder = JSONDecoder()
        guard let summaries = try? decoder.decode([String].self, from: data) else {
            return nil
        }
        
        // Check if summaries are still valid (less than 24 hours old)
        if let date = UserDefaults.standard.object(forKey: "hairImageSummariesDate") as? Date {
            let hoursSinceCreation = Date().timeIntervalSince(date) / 3600
            if hoursSinceCreation > 24 {
                print("⏰ Image summaries are older than 24 hours, regenerating...")
                UserDefaults.standard.removeObject(forKey: "hairImageSummaries")
                UserDefaults.standard.removeObject(forKey: "hairImageSummariesDate")
                return nil
            }
        }
        
        print("📋 Retrieved \(summaries.count) stored image summaries")
        return summaries
    }
} 