import Foundation
import UIKit
import SwiftUI

class AnalysisService: ObservableObject {
    static let shared = AnalysisService()
    
    @Published var hairAnalysisResult: HairAnalysisResult?
    @Published var eyebrowAnalysisResult: EyebrowAnalysisResult?
    @Published var beardAnalysisResult: BeardAnalysisResult?
    @Published var isAnalysisComplete = false
    @Published var analysisError: String?
    @Published var useAssetTraining = true // Toggle for using asset training data
    
    private let assetTrainingService = AssetBasedTrainingService.shared
    
    // Store the images used for the current analysis
    private var currentAnalysisImages: [UIImage] = []
    
    private init() {}
    
    // MARK: - Reset Analysis State
    func resetAnalysisState() {
        DispatchQueue.main.async {
            self.isAnalysisComplete = false
            self.analysisError = nil
            self.currentAnalysisImages = []
        }
        print("🔄 Analysis state reset")
    }
    
    // MARK: - Hair Analysis Management
    func analyzeHairImages(_ images: [UIImage]) async {
        print("🔍 Starting hair analysis for \(images.count) images")
        
        // Reset state at the beginning
        await MainActor.run {
            self.resetAnalysisState()
        }
        
        // Store images for history logging
        currentAnalysisImages = images
        
        do {
            // Use optimized analysis for faster results
            let result = try await performOptimizedAnalysis(images)
            
            await MainActor.run {
                self.hairAnalysisResult = result
                self.analysisError = nil
                print("✅ Optimized hair analysis completed successfully")
                
                // Store the new analysis results
                UserDefaults.standard.set(Date(), forKey: "lastAnalysisDate")
            }
            
            // Store analysis results in UserDefaults for persistence
            await storeAnalysisResults(result)
            
            // Create analysis session and wait for it to complete
            await createHairAnalysisSession(result: result)
            
            // Trigger face shape analysis using the front view image (in background)
            if let frontViewImage = currentAnalysisImages.first {
                Task {
                    await FaceShapeAnalysisService.shared.analyzeFaceShape(from: frontViewImage)
                }
            }
            
            // Now that everything is complete, signal completion
            await MainActor.run {
                self.isAnalysisComplete = true
                // Trigger UI updates
                NotificationCenter.default.post(name: NSNotification.Name("AnalysisCompleted"), object: result)
                NotificationCenter.default.post(name: NSNotification.Name("HairAnalysisCompleted"), object: result)
            }
            
            print("✅ Hair analysis workflow completed successfully")
            
        } catch {
            print("❌ Hair analysis failed: \(error.localizedDescription)")
            
            // Try fallback analysis with simpler approach
            do {
                let fallbackResult = try await performFallbackAnalysis(images)
                await MainActor.run {
                    self.hairAnalysisResult = fallbackResult
                    self.analysisError = nil
                    print("✅ Fallback analysis completed successfully")
                    
                    // Store the new analysis results
                    UserDefaults.standard.set(Date(), forKey: "lastAnalysisDate")
                }
                await storeAnalysisResults(fallbackResult)
                
                // Create analysis session and wait for it to complete
                await createHairAnalysisSession(result: fallbackResult)
                
                // Now that everything is complete, signal completion
                await MainActor.run {
                    self.isAnalysisComplete = true
                    // Trigger UI updates
                    NotificationCenter.default.post(name: NSNotification.Name("AnalysisCompleted"), object: fallbackResult)
                    NotificationCenter.default.post(name: NSNotification.Name("HairAnalysisCompleted"), object: fallbackResult)
                }
            } catch {
                await MainActor.run {
                    self.analysisError = error.localizedDescription
                    self.isAnalysisComplete = false
                    self.hairAnalysisResult = nil
                    print("❌ Analysis failed - no fallback results")
                }
            }
        }
    }
    
    // MARK: - Eyebrow Analysis Management
    func analyzeEyebrowImages(_ images: [UIImage]) async {
        print("👁 Starting eyebrow analysis for \(images.count) images")
        
        // Reset state at the beginning
        await MainActor.run {
            self.resetAnalysisState()
        }
        
        // Store images for history logging
        currentAnalysisImages = images
        
        do {
            // Use optimized analysis for faster results
            let result = try await performOptimizedEyebrowAnalysis(images)
            
            await MainActor.run {
                self.eyebrowAnalysisResult = result
                self.analysisError = nil
                print("✅ Optimized eyebrow analysis completed successfully")
                
                // Store the new analysis results
                UserDefaults.standard.set(Date(), forKey: "lastEyebrowAnalysisDate")
            }
            
            // Store analysis results in UserDefaults for persistence
            await storeEyebrowAnalysisResults(result)
            
            // Create analysis session and wait for it to complete
            await createEyebrowAnalysisSession(result: result)
            
            // Now that everything is complete, signal completion
            await MainActor.run {
                self.isAnalysisComplete = true
                // Trigger UI updates
                NotificationCenter.default.post(name: NSNotification.Name("AnalysisCompleted"), object: result)
                NotificationCenter.default.post(name: NSNotification.Name("EyebrowAnalysisCompleted"), object: result)
            }
            
            print("✅ Eyebrow analysis workflow completed successfully")
            
        } catch {
            print("❌ Eyebrow analysis failed: \(error.localizedDescription)")
            
            // Try fallback analysis with simpler approach
            do {
                let fallbackResult = try await performFallbackEyebrowAnalysis(images)
                await MainActor.run {
                    self.eyebrowAnalysisResult = fallbackResult
                    self.analysisError = nil
                    print("✅ Fallback eyebrow analysis completed successfully")
                    
                    // Store the new analysis results
                    UserDefaults.standard.set(Date(), forKey: "lastEyebrowAnalysisDate")
                }
                await storeEyebrowAnalysisResults(fallbackResult)
                
                // Create analysis session and wait for it to complete
                await createEyebrowAnalysisSession(result: fallbackResult)
                
                // Now that everything is complete, signal completion
                await MainActor.run {
                    self.isAnalysisComplete = true
                    // Trigger UI updates
                    NotificationCenter.default.post(name: NSNotification.Name("AnalysisCompleted"), object: fallbackResult)
                    NotificationCenter.default.post(name: NSNotification.Name("EyebrowAnalysisCompleted"), object: fallbackResult)
                }
            } catch {
                await MainActor.run {
                    self.analysisError = error.localizedDescription
                    self.isAnalysisComplete = false
                    self.eyebrowAnalysisResult = nil
                    print("❌ Eyebrow analysis failed - no fallback results")
                }
            }
        }
    }
    
    // MARK: - Beard Analysis Management
    func analyzeBeardImages(_ images: [UIImage]) async {
        print("🧔 Starting beard analysis for \(images.count) images")
        
        // Reset state at the beginning
        await MainActor.run {
            self.resetAnalysisState()
        }
        
        // Store images for history logging
        currentAnalysisImages = images
        
        do {
            // Use optimized analysis for faster results
            let result = try await performOptimizedBeardAnalysis(images)
            
            await MainActor.run {
                self.beardAnalysisResult = result
                self.analysisError = nil
                print("✅ Optimized beard analysis completed successfully")
                
                // Store the new analysis results
                UserDefaults.standard.set(Date(), forKey: "lastBeardAnalysisDate")
            }
            
            // Store analysis results in UserDefaults for persistence
            await storeBeardAnalysisResults(result)
            
            // Create analysis session and wait for it to complete
            await createBeardAnalysisSession(result: result)
            
            // Now that everything is complete, signal completion
            await MainActor.run {
                self.isAnalysisComplete = true
                // Trigger UI updates
                NotificationCenter.default.post(name: NSNotification.Name("AnalysisCompleted"), object: result)
                NotificationCenter.default.post(name: NSNotification.Name("BeardAnalysisCompleted"), object: result)
            }
            
            print("✅ Beard analysis workflow completed successfully")
            
        } catch {
            print("❌ Beard analysis failed: \(error.localizedDescription)")
            await MainActor.run {
                self.analysisError = "Analysis failed: \(error.localizedDescription)"
                self.isAnalysisComplete = false
            }
        }
    }
    
    // MARK: - Optimized Analysis (Faster Processing)
    private func performOptimizedAnalysis(_ images: [UIImage]) async throws -> HairAnalysisResult {
        print("⚡ Performing optimized hair analysis for faster processing")
        
        // Prepare content with user images (optimized for speed)
        var content: [[String: Any]] = [
            [
                "type": "text",
                "text": createOptimizedPrompt()
            ]
        ]
        
        // Add the actual uploaded user images (smaller size for faster processing)
        for (index, image) in images.enumerated() {
            let resizedImage = resizeImage(image, maxSize: 256)
            if let imageData = resizedImage.jpegData(compressionQuality: 0.3) {
                let base64Image = imageData.base64EncodedString()
                content.append([
                    "type": "image_url",
                    "image_url": [
                        "url": "data:image/jpeg;base64,\(base64Image)",
                        "detail": "low"
                    ]
                ])
                print("📸 Added optimized image \(index + 1) to analysis")
            }
        }
        
        // Make optimized API request with faster parameters
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                [
                    "role": "system",
                    "content": "You are an expert hair analyst. Respond with valid JSON only."
                ],
                [
                    "role": "user",
                    "content": content
                ]
            ],
            "max_tokens": 1500,
            "temperature": 0.1,
            "response_format": ["type": "json_object"]
        ]
        
        print("⚡ Making optimized hair analysis request...")
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
        }
        
        // Parse optimized response
        return try parseAnalysisResponse(content)
    }
    
    private func performOptimizedEyebrowAnalysis(_ images: [UIImage]) async throws -> EyebrowAnalysisResult {
        print("⚡ Performing optimized eyebrow analysis for faster processing")
        
        // Prepare content with user images (optimized for speed)
        var content: [[String: Any]] = [
            [
                "type": "text",
                "text": createOptimizedEyebrowPrompt()
            ]
        ]
        
        // Add the actual uploaded user images (smaller size for faster processing)
        for (index, image) in images.enumerated() {
            let resizedImage = resizeImage(image, maxSize: 256)
            if let imageData = resizedImage.jpegData(compressionQuality: 0.3) {
                let base64Image = imageData.base64EncodedString()
                content.append([
                    "type": "image_url",
                    "image_url": [
                        "url": "data:image/jpeg;base64,\(base64Image)",
                        "detail": "low"
                    ]
                ])
                print("📸 Added optimized eyebrow image \(index + 1) to analysis")
            }
        }
        
        // Make optimized API request with faster parameters
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                [
                    "role": "system",
                    "content": "You are an expert eyebrow analyst. Respond with valid JSON only."
                ],
                [
                    "role": "user",
                    "content": content
                ]
            ],
            "max_tokens": 1000,
            "temperature": 0.1,
            "response_format": ["type": "json_object"]
        ]
        
        print("⚡ Making optimized eyebrow analysis request...")
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
        }
        
        // Parse optimized response
        return try parseEyebrowAnalysisResponse(content)
    }
    
    private func performOptimizedBeardAnalysis(_ images: [UIImage]) async throws -> BeardAnalysisResult {
        print("⚡ Performing optimized beard analysis for faster processing")
        
        // Prepare content with user images (optimized for speed)
        var content: [[String: Any]] = [
            [
                "type": "text",
                "text": createOptimizedBeardPrompt()
            ]
        ]
        
        // Add the actual uploaded user images (smaller size for faster processing)
        for (index, image) in images.enumerated() {
            let resizedImage = resizeImage(image, maxSize: 256)
            if let imageData = resizedImage.jpegData(compressionQuality: 0.3) {
                let base64Image = imageData.base64EncodedString()
                content.append([
                    "type": "image_url",
                    "image_url": [
                        "url": "data:image/jpeg;base64,\(base64Image)",
                        "detail": "low"
                    ]
                ])
                print("📸 Added optimized beard image \(index + 1) to analysis")
            }
        }
        
        // Make optimized API request with faster parameters
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                [
                    "role": "system",
                    "content": "You are an expert beard analyst. Respond with valid JSON only."
                ],
                [
                    "role": "user",
                    "content": content
                ]
            ],
            "max_tokens": 1500,
            "temperature": 0.1,
            "response_format": ["type": "json_object"]
        ]
        
        print("⚡ Making optimized beard analysis request...")
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid API response format"])
        }
        
        print("🔍 Received optimized beard analysis response: \(content.prefix(200))...")
        return try parseBeardAnalysisResponse(content)
    }
    
    // MARK: - Fallback Analysis
    private func performFallbackAnalysis(_ images: [UIImage]) async throws -> HairAnalysisResult {
        print("🔄 Performing fallback analysis with simplified approach")
        
        // Use only the first image for fallback to reduce payload
        guard let firstImage = images.first else {
            throw NSError(domain: "AnalysisError", code: 400, userInfo: [NSLocalizedDescriptionKey: "No images provided"])
        }
        
        let resizedImage = resizeImage(firstImage, maxSize: 384)
        guard let imageData = resizedImage.jpegData(compressionQuality: 0.6) else {
            throw NSError(domain: "AnalysisError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Failed to process image"])
        }
        
        let base64Image = imageData.base64EncodedString()
        
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                [
                    "role": "system",
                    "content": "You are a hair analysis expert. Respond only with valid JSON."
                ],
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": createSimplifiedPrompt()
                        ],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(base64Image)",
                                "detail": "low"
                            ]
                        ]
                    ]
                ]
            ],
            "max_tokens": 1500,
            "temperature": 0.3
        ]
        
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid fallback response"])
        }
        
        return try parseAnalysisResponse(content)
    }
    
    private func performFallbackEyebrowAnalysis(_ images: [UIImage]) async throws -> EyebrowAnalysisResult {
        print("🔄 Performing fallback eyebrow analysis with simplified approach")
        
        // Use only the first image for fallback to reduce payload
        guard let firstImage = images.first else {
            throw NSError(domain: "AnalysisError", code: 400, userInfo: [NSLocalizedDescriptionKey: "No images provided"])
        }
        
        let resizedImage = resizeImage(firstImage, maxSize: 384)
        guard let imageData = resizedImage.jpegData(compressionQuality: 0.6) else {
            throw NSError(domain: "AnalysisError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Failed to process image"])
        }
        
        let base64Image = imageData.base64EncodedString()
        
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                [
                    "role": "system",
                    "content": "You are an eyebrow analysis expert. Respond only with valid JSON."
                ],
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": createSimplifiedEyebrowPrompt()
                        ],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(base64Image)",
                                "detail": "low"
                            ]
                        ]
                    ]
                ]
            ],
            "max_tokens": 1000,
            "temperature": 0.3
        ]
        
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid fallback response"])
        }
        
        return try parseEyebrowAnalysisResponse(content)
    }
    
    // MARK: - Prompt Creation
    private func createOptimizedPrompt() -> String {
        return """
        Analyze hair images and provide assessment. Return ONLY valid JSON:
        {
            "hair_type": {"value": "Straight/Wavy/Curly/Coily", "insight": "brief explanation"},
            "porosity": {"value": "Low/Medium/High", "insight": "brief explanation"},
            "hair_health": {"value": 0-100, "insight": "brief explanation"},
            "hair_density": {"value": 0-100, "insight": "brief explanation"},
            "hairline_recession": {"value": 0-100, "insight": "brief explanation"},
            "crown_thinning": {"value": 0-100, "insight": "brief explanation"},
            "hair_thickness": {"value": 0-100, "insight": "brief explanation"},
            "scalp_condition": {"value": 0-100, "insight": "brief explanation"}
        }
        """
    }
    
    private func createOptimizedEyebrowPrompt() -> String {
        return """
        Analyze eyebrow images and provide assessment. Return ONLY valid JSON:
        {
            "brow_shape": {"value": "Thin/Medium/Thick", "insight": "brief explanation"},
            "brow_density": {"value": 0-100, "insight": "brief explanation"},
            "symmetry": {"value": 0-100, "insight": "brief explanation"},
            "hair_health": {"value": 0-100, "insight": "brief explanation"},
            "brow_length": {"value": "Short/Medium/Long", "insight": "brief explanation"},
            "arch_height": {"value": 0-100, "insight": "brief explanation"}
        }
        """
    }
    
    private func createOptimizedBeardPrompt() -> String {
        return """
        Analyze beard images and provide assessment. Return ONLY valid JSON:
        {
            "coverage": {"value": 0-100, "insight": "brief explanation"},
            "texture": {"value": "Coarse/Medium/Fine", "insight": "brief explanation"},
            "density": {"value": 0-100, "insight": "brief explanation"},
            "health": {"value": 0-100, "insight": "brief explanation"},
            "growth_pattern": {"value": "Even/Patchy/Irregular", "insight": "brief explanation"},
            "mustache": {"value": 0-100, "insight": "brief explanation"}
        }
        """
    }
    
    private func createSimplifiedPrompt() -> String {
        return """
        Quick hair analysis. Return ONLY valid JSON:
        {
            "hair_type": {"value": "Straight", "insight": "Analysis based on visible texture"},
            "porosity": {"value": "Medium", "insight": "Standard porosity observed"},
            "hair_health": {"value": 70, "insight": "Good overall health"},
            "hair_density": {"value": 65, "insight": "Moderate density"},
            "hairline_recession": {"value": 10, "insight": "Minimal recession"},
            "crown_thinning": {"value": 5, "insight": "No significant thinning"},
            "hair_thickness": {"value": 60, "insight": "Medium thickness"},
            "scalp_condition": {"value": 75, "insight": "Healthy scalp"}
        }
        """
    }
    
    private func createSimplifiedEyebrowPrompt() -> String {
        return """
        Quick eyebrow analysis. Return ONLY valid JSON:
        {
            "brow_shape": {"value": "Medium", "insight": "Analysis based on visible density"},
            "brow_density": {"value": 70, "insight": "Moderate density"},
            "symmetry": {"value": 75, "insight": "Good symmetry"},
            "hair_health": {"value": 80, "insight": "Healthy brows"},
            "brow_length": {"value": "Medium", "insight": "Standard length"},
            "arch_height": {"value": 65, "insight": "Moderate arch height"}
        }
        """
    }
    
    // MARK: - Response Parsing
    private func parseAnalysisResponse(_ response: String) throws -> HairAnalysisResult {
        print("📋 Parsing response: \(response.prefix(200))...")
        
        // Clean the response
        var cleanedResponse = response.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove markdown if present
        cleanedResponse = cleanedResponse
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Try to extract JSON
        if let jsonStart = cleanedResponse.firstIndex(of: "{"),
           let jsonEnd = cleanedResponse.lastIndex(of: "}") {
            cleanedResponse = String(cleanedResponse[jsonStart...jsonEnd])
        }
        
        guard let data = cleanedResponse.data(using: .utf8) else {
            print("❌ Failed to convert to data")
            throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON string"])
        }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let json = json else {
                throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to parse JSON"])
            }
            
            // Parse each category with fallbacks
            let hairType = try parseAnalysisItem(json["hair_type"], isLabel: true, fallbackValue: "Straight", fallbackInsight: "Unable to determine hair type")
            let porosity = try parseAnalysisItem(json["porosity"], isLabel: true, fallbackValue: "Medium", fallbackInsight: "Unable to determine porosity")
            let hairHealth = try parseAnalysisItem(json["hair_health"], isLabel: false, fallbackValue: "70", fallbackInsight: "Good overall hair health")
            let hairDensity = try parseAnalysisItem(json["hair_density"], isLabel: false, fallbackValue: "65", fallbackInsight: "Moderate hair density")
            let hairlineRecession = try parseAnalysisItem(json["hairline_recession"], isLabel: false, fallbackValue: "10", fallbackInsight: "Minimal hairline recession")
            let crownThinning = try parseAnalysisItem(json["crown_thinning"], isLabel: false, fallbackValue: "5", fallbackInsight: "No significant crown thinning")
            let hairThickness = try parseAnalysisItem(json["hair_thickness"], isLabel: false, fallbackValue: "60", fallbackInsight: "Medium hair thickness")
            let scalpCondition = try parseAnalysisItem(json["scalp_condition"], isLabel: false, fallbackValue: "75", fallbackInsight: "Healthy scalp condition")
            
            return HairAnalysisResult(
                hairType: hairType,
                porosity: porosity,
                hairHealth: hairHealth,
                hairDensity: hairDensity,
                hairlineRecession: hairlineRecession,
                crownThinning: crownThinning,
                hairThickness: hairThickness,
                scalpCondition: scalpCondition
            )
            
        } catch {
            print("❌ JSON parsing failed: \(error)")
            // Return default values if parsing fails
            return createDefaultAnalysisResult()
        }
    }
    
    private func parseEyebrowAnalysisResponse(_ response: String) throws -> EyebrowAnalysisResult {
        print("📋 Parsing eyebrow response: \(response.prefix(200))...")
        
        // Clean the response
        var cleanedResponse = response.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove markdown if present
        cleanedResponse = cleanedResponse
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Try to extract JSON
        if let jsonStart = cleanedResponse.firstIndex(of: "{"),
           let jsonEnd = cleanedResponse.lastIndex(of: "}") {
            cleanedResponse = String(cleanedResponse[jsonStart...jsonEnd])
        }
        
        guard let data = cleanedResponse.data(using: .utf8) else {
            print("❌ Failed to convert to data")
            throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON string"])
        }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let json = json else {
                throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to parse JSON"])
            }
            
            // Parse each category with fallbacks
            let browShape = try parseAnalysisItem(json["brow_shape"], isLabel: true, fallbackValue: "Medium", fallbackInsight: "Unable to determine eyebrow shape")
            let browDensity = try parseAnalysisItem(json["brow_density"], isLabel: false, fallbackValue: "70", fallbackInsight: "Moderate density")
            let symmetry = try parseAnalysisItem(json["symmetry"], isLabel: false, fallbackValue: "75", fallbackInsight: "Good symmetry")
            let hairHealth = try parseAnalysisItem(json["hair_health"], isLabel: false, fallbackValue: "80", fallbackInsight: "Healthy brows")
            let browLength = try parseAnalysisItem(json["brow_length"], isLabel: true, fallbackValue: "Medium", fallbackInsight: "Standard length")
            let archHeight = try parseAnalysisItem(json["arch_height"], isLabel: false, fallbackValue: "65", fallbackInsight: "Moderate arch height")
            
            return EyebrowAnalysisResult(
                browDensity: browDensity,
                browShape: browShape,
                symmetry: symmetry,
                hairHealth: hairHealth,
                browLength: browLength,
                archHeight: archHeight
            )
            
        } catch {
            print("❌ JSON parsing failed: \(error)")
            // Return default values if parsing fails
            return EyebrowAnalysisResult.defaultResult()
        }
    }
    
    private func parseBeardAnalysisResponse(_ response: String) throws -> BeardAnalysisResult {
        print("📋 Parsing beard response: \(response.prefix(200))...")
        
        // Clean the response
        var cleanedResponse = response.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove markdown if present
        cleanedResponse = cleanedResponse
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Try to extract JSON
        if let jsonStart = cleanedResponse.firstIndex(of: "{"),
           let jsonEnd = cleanedResponse.lastIndex(of: "}") {
            cleanedResponse = String(cleanedResponse[jsonStart...jsonEnd])
        }
        
        guard let data = cleanedResponse.data(using: .utf8) else {
            print("❌ Failed to convert to data")
            throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON string"])
        }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let json = json else {
                throw NSError(domain: "AnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to parse JSON"])
            }
            
            // Parse each category with fallbacks
            let coverage = try parseAnalysisItem(json["coverage"], isLabel: false, fallbackValue: "70", fallbackInsight: "Moderate coverage")
            let texture = try parseAnalysisItem(json["texture"], isLabel: true, fallbackValue: "Medium", fallbackInsight: "Moderate beard texture")
            let density = try parseAnalysisItem(json["density"], isLabel: false, fallbackValue: "70", fallbackInsight: "Moderate beard density")
            let health = try parseAnalysisItem(json["health"], isLabel: false, fallbackValue: "75", fallbackInsight: "Good beard health")
            let growthPattern = try parseAnalysisItem(json["growth_pattern"], isLabel: true, fallbackValue: "Even", fallbackInsight: "Even growth pattern")
            let mustache = try parseAnalysisItem(json["mustache"], isLabel: false, fallbackValue: "70", fallbackInsight: "Moderate mustache fullness")
            
            return BeardAnalysisResult(
                coverage: coverage,
                texture: texture,
                density: density,
                health: health,
                growthPattern: growthPattern,
                mustache: mustache
            )
            
        } catch {
            print("❌ JSON parsing failed: \(error)")
            // Return default values if parsing fails
            return BeardAnalysisResult.defaultResult()
        }
    }
    
    private func parseAnalysisItem(_ data: Any?, isLabel: Bool, fallbackValue: String, fallbackInsight: String) throws -> AnalysisItem {
        guard let itemData = data as? [String: Any] else {
            return AnalysisItem(value: fallbackValue, insight: fallbackInsight, numericValue: isLabel ? nil : Int(fallbackValue))
        }
        
        let value: String
        if let stringValue = itemData["value"] as? String {
            value = stringValue
        } else if let intValue = itemData["value"] as? Int {
            value = String(intValue)
        } else if let doubleValue = itemData["value"] as? Double {
            value = String(Int(doubleValue))
        } else {
            value = fallbackValue
        }
        
        let insight = itemData["insight"] as? String ?? fallbackInsight
        let numericValue = isLabel ? nil : Int(value) ?? Int(fallbackValue)
        
        return AnalysisItem(value: value, insight: insight, numericValue: numericValue)
    }
    
    private func createDefaultAnalysisResult() -> HairAnalysisResult {
        return HairAnalysisResult(
            hairType: AnalysisItem(value: "Straight", insight: "Analysis pending", numericValue: nil),
            porosity: AnalysisItem(value: "Medium", insight: "Analysis pending", numericValue: nil),
            hairHealth: AnalysisItem(value: "70", insight: "Good overall health", numericValue: 70),
            hairDensity: AnalysisItem(value: "65", insight: "Moderate density", numericValue: 65),
            hairlineRecession: AnalysisItem(value: "10", insight: "Minimal recession", numericValue: 10),
            crownThinning: AnalysisItem(value: "5", insight: "No significant thinning", numericValue: 5),
            hairThickness: AnalysisItem(value: "60", insight: "Medium thickness", numericValue: 60),
            scalpCondition: AnalysisItem(value: "75", insight: "Healthy scalp", numericValue: 75)
        )
    }
    
    // MARK: - Image Processing
    private func resizeImage(_ image: UIImage, maxSize: CGFloat) -> UIImage {
        let size = image.size
        let scale = min(maxSize / size.width, maxSize / size.height)
        
        if scale >= 1.0 {
            return image
        }
        
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        UIGraphicsBeginImageContextWithOptions(newSize, false, 0.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return resizedImage ?? image
    }
    
    // MARK: - Results Management
    func getHairResults() -> [[String: Any]] {
        guard let result = hairAnalysisResult else {
            // Return default empty results
            return [
                ["title": "Hair Type", "type": "label", "valueLabel": "Not Available", "insight": "Complete a scan to see results"],
                ["title": "Porosity", "type": "label", "valueLabel": "Not Available", "insight": "Complete a scan to see results"],
                ["title": "Hair Health", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Hair Density", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Hairline Recession", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Crown Thinning", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Hair Thickness", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Scalp Condition", "type": "score", "value": 0, "insight": "Complete a scan to see results"]
            ]
        }
        
        let results = [
            ["title": "Hair Type", "type": "label", "valueLabel": result.hairType.value, "insight": result.hairType.insight],
            ["title": "Porosity", "type": "label", "valueLabel": result.porosity.value, "insight": result.porosity.insight],
            ["title": "Hair Health", "type": "score", "value": result.hairHealth.numericValue ?? 0, "insight": result.hairHealth.insight],
            ["title": "Hair Density", "type": "score", "value": result.hairDensity.numericValue ?? 0, "insight": result.hairDensity.insight],
            ["title": "Hairline Recession", "type": "score", "value": result.hairlineRecession.numericValue ?? 0, "insight": result.hairlineRecession.insight],
            ["title": "Crown Thinning", "type": "score", "value": result.crownThinning.numericValue ?? 0, "insight": result.crownThinning.insight],
            ["title": "Hair Thickness", "type": "score", "value": result.hairThickness.numericValue ?? 0, "insight": result.hairThickness.insight],
            ["title": "Scalp Condition", "type": "score", "value": result.scalpCondition.numericValue ?? 0, "insight": result.scalpCondition.insight]
        ]
        
        return results
    }
    
    func getEyebrowResults() -> [[String: Any]] {
        guard let result = eyebrowAnalysisResult else {
            // Return default empty results
            return [
                ["title": "Brow Density", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Brow Shape", "type": "label", "valueLabel": "Not Available", "insight": "Complete a scan to see results"],
                ["title": "Symmetry", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Hair Health", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Brow Length", "type": "label", "valueLabel": "Not Available", "insight": "Complete a scan to see results"],
                ["title": "Arch Height", "type": "score", "value": 0, "insight": "Complete a scan to see results"]
            ]
        }
        
        let results = [
            ["title": "Brow Density", "type": "score", "value": result.browDensity.numericValue ?? 0, "insight": result.browDensity.insight],
            ["title": "Brow Shape", "type": "label", "valueLabel": result.browShape.value, "insight": result.browShape.insight],
            ["title": "Symmetry", "type": "score", "value": result.symmetry.numericValue ?? 0, "insight": result.symmetry.insight],
            ["title": "Hair Health", "type": "score", "value": result.hairHealth.numericValue ?? 0, "insight": result.hairHealth.insight],
            ["title": "Brow Length", "type": "label", "valueLabel": result.browLength.value, "insight": result.browLength.insight],
            ["title": "Arch Height", "type": "score", "value": result.archHeight.numericValue ?? 0, "insight": result.archHeight.insight]
        ]
        
        return results
    }
    
    func getBeardResults() -> [[String: Any]] {
        guard let result = beardAnalysisResult else {
            // Return default empty results
            return [
                ["title": "Coverage", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Texture", "type": "label", "valueLabel": "Not Available", "insight": "Complete a scan to see results"],
                ["title": "Density", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Health", "type": "score", "value": 0, "insight": "Complete a scan to see results"],
                ["title": "Growth Pattern", "type": "label", "valueLabel": "Not Available", "insight": "Complete a scan to see results"],
                ["title": "Mustache", "type": "score", "value": 0, "insight": "Complete a scan to see results"]
            ]
        }
        
        let results = [
            ["title": "Coverage", "type": "score", "value": result.coverage.numericValue ?? 0, "insight": result.coverage.insight],
            ["title": "Texture", "type": "label", "valueLabel": result.texture.value, "insight": result.texture.insight],
            ["title": "Density", "type": "score", "value": result.density.numericValue ?? 0, "insight": result.density.insight],
            ["title": "Health", "type": "score", "value": result.health.numericValue ?? 0, "insight": result.health.insight],
            ["title": "Growth Pattern", "type": "label", "valueLabel": result.growthPattern.value, "insight": result.growthPattern.insight],
            ["title": "Mustache", "type": "score", "value": result.mustache.numericValue ?? 0, "insight": result.mustache.insight]
        ]
        
        return results
    }
    
    // MARK: - Persistence
    private func storeAnalysisResults(_ result: HairAnalysisResult) async {
        let encoder = JSONEncoder()
        
        do {
            let data = try encoder.encode(result)
            let timestamp = Date()
            
            // Store the analysis result with timestamp
            UserDefaults.standard.set(data, forKey: "hairAnalysisResult")
            UserDefaults.standard.set(timestamp, forKey: "hairAnalysisDate")
            
            // Also store in a timestamped key for multiple analyses
            let timestampKey = "hairAnalysisResult_\(timestamp.timeIntervalSince1970)"
            UserDefaults.standard.set(data, forKey: timestampKey)
            UserDefaults.standard.set(timestamp, forKey: "\(timestampKey)_date")
            
            print("💾 Hair analysis results stored successfully with timestamp: \(timestamp)")
        } catch {
            print("❌ Failed to store hair analysis results: \(error)")
        }
    }
    
    private func storeEyebrowAnalysisResults(_ result: EyebrowAnalysisResult) async {
        let encoder = JSONEncoder()
        
        do {
            let data = try encoder.encode(result)
            let timestamp = Date()
            
            // Store the analysis result with timestamp
            UserDefaults.standard.set(data, forKey: "eyebrowAnalysisResult")
            UserDefaults.standard.set(timestamp, forKey: "eyebrowAnalysisDate")
            
            // Also store in a timestamped key for multiple analyses
            let timestampKey = "eyebrowAnalysisResult_\(timestamp.timeIntervalSince1970)"
            UserDefaults.standard.set(data, forKey: timestampKey)
            UserDefaults.standard.set(timestamp, forKey: "\(timestampKey)_date")
            
            print("💾 Eyebrow analysis results stored successfully with timestamp: \(timestamp)")
        } catch {
            print("❌ Failed to store eyebrow analysis results: \(error)")
        }
    }
    
    private func storeBeardAnalysisResults(_ result: BeardAnalysisResult) async {
        let encoder = JSONEncoder()
        
        do {
            let data = try encoder.encode(result)
            let timestamp = Date()
            
            // Store the analysis result with timestamp
            UserDefaults.standard.set(data, forKey: "beardAnalysisResult")
            UserDefaults.standard.set(timestamp, forKey: "beardAnalysisDate")
            
            // Also store in a timestamped key for multiple analyses
            let timestampKey = "beardAnalysisResult_\(timestamp.timeIntervalSince1970)"
            UserDefaults.standard.set(data, forKey: timestampKey)
            UserDefaults.standard.set(timestamp, forKey: "\(timestampKey)_date")
            
            print("💾 Beard analysis results stored successfully with timestamp: \(timestamp)")
        } catch {
            print("❌ Failed to store beard analysis results: \(error)")
        }
    }
    
    func loadStoredAnalysisResults() {
        // Load the most recent hair analysis from ScanHistoryService
        let mostRecentHairAnalysis = ScanHistoryService.shared.getMostRecentHairAnalysis()
        
        DispatchQueue.main.async {
            self.hairAnalysisResult = mostRecentHairAnalysis
            print("📱 Loaded most recent hair analysis from ScanHistoryService")
        }
    }
    
    func loadStoredEyebrowAnalysisResults() {
        // Load the most recent eyebrow analysis from ScanHistoryService
        let mostRecentEyebrowAnalysis = ScanHistoryService.shared.getMostRecentEyebrowAnalysis()
        
        DispatchQueue.main.async {
            self.eyebrowAnalysisResult = mostRecentEyebrowAnalysis
            print("📱 Loaded most recent eyebrow analysis from ScanHistoryService")
        }
    }
    
    func loadStoredBeardAnalysisResults() {
        // Load the most recent beard analysis from ScanHistoryService
        let mostRecentBeardAnalysis = ScanHistoryService.shared.getMostRecentBeardAnalysis()
        
        DispatchQueue.main.async {
            self.beardAnalysisResult = mostRecentBeardAnalysis
            print("📱 Loaded most recent beard analysis from ScanHistoryService")
        }
    }
    
    func clearAnalysisResults() {
        hairAnalysisResult = nil
        isAnalysisComplete = false
        analysisError = nil
        UserDefaults.standard.removeObject(forKey: "hairAnalysisResult")
        UserDefaults.standard.removeObject(forKey: "hairAnalysisDate")
        print("🗑️ Hair analysis results cleared")
    }
    
    func clearEyebrowAnalysisResults() {
        eyebrowAnalysisResult = nil
        isAnalysisComplete = false
        analysisError = nil
        UserDefaults.standard.removeObject(forKey: "eyebrowAnalysisResult")
        UserDefaults.standard.removeObject(forKey: "eyebrowAnalysisDate")
        print("🗑️ Eyebrow analysis results cleared")
    }
    
    func clearBeardAnalysisResults() {
        beardAnalysisResult = nil
        isAnalysisComplete = false
        analysisError = nil
        UserDefaults.standard.removeObject(forKey: "beardAnalysisResult")
        UserDefaults.standard.removeObject(forKey: "beardAnalysisDate")
        print("🗑️ Beard analysis results cleared")
    }
    
    // MARK: - Analysis Session Creation
    private func createHairAnalysisSession(result: HairAnalysisResult) async {
        // Wait a moment to ensure scans are properly uploaded
        try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
        
        // Refresh scan history to get the latest scans
        await ScanHistoryService.shared.fetchScanHistory()
        
        let latestScans = Array(ScanHistoryService.shared.scanHistory.prefix(4).reversed())
        if !latestScans.isEmpty {
            // Check if we already have a session for these exact scans
            let latestScanDate = latestScans.first?.createdAt ?? Date()
            let existingSession = ScanHistoryService.shared.analysisSessions.first { session in
                // Check if session has the exact same scans by comparing scan IDs
                let sessionScans = session.scans
                if sessionScans.count == latestScans.count {
                    // Compare scan IDs to ensure they are the exact same scans
                    let sessionScanIds = Set(sessionScans.map { $0.id })
                    let latestScanIds = Set(latestScans.map { $0.id })
                    return sessionScanIds == latestScanIds
                }
                return false
            }
            
            if existingSession == nil {
                let session = AnalysisSession(
                    sessionDate: latestScanDate,
                    scans: latestScans,
                    hairAnalysisResults: result,
                    eyebrowAnalysisResults: nil,
                    beardAnalysisResults: nil,
                    sessionType: .hair
                )
                
                // Add to scan history
                ScanHistoryService.shared.addAnalysisSession(session)
                print("✅ Created new hair analysis session with \(latestScans.count) scans")
            } else {
                print("✅ Hair analysis session already exists for these exact scans")
            }
        }
        
        // Final refresh to ensure proper session grouping
        await ScanHistoryService.shared.fetchScanHistory()
    }
    
    private func createEyebrowAnalysisSession(result: EyebrowAnalysisResult) async {
        // Wait a moment to ensure scans are properly uploaded
        try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
        
        // Refresh scan history to get the latest scans
        await ScanHistoryService.shared.fetchScanHistory()
        
        let latestScans = Array(ScanHistoryService.shared.scanHistory.prefix(1).reversed())
        if !latestScans.isEmpty {
            // Check if we already have a session for these exact scans
            let latestScanDate = latestScans.first?.createdAt ?? Date()
            let existingSession = ScanHistoryService.shared.analysisSessions.first { session in
                // Check if session has the exact same scans by comparing scan IDs
                let sessionScans = session.scans
                if sessionScans.count == latestScans.count {
                    // Compare scan IDs to ensure they are the exact same scans
                    let sessionScanIds = Set(sessionScans.map { $0.id })
                    let latestScanIds = Set(latestScans.map { $0.id })
                    return sessionScanIds == latestScanIds
                }
                return false
            }
            
            if existingSession == nil {
                // Create eyebrow-specific session with eyebrow analysis results
                let session = AnalysisSession(
                    sessionDate: latestScanDate,
                    scans: latestScans,
                    hairAnalysisResults: nil,
                    eyebrowAnalysisResults: result,
                    beardAnalysisResults: nil,
                    sessionType: .eyebrow
                )
                
                // Add to scan history
                ScanHistoryService.shared.addAnalysisSession(session)
                print("✅ Created new eyebrow analysis session with \(latestScans.count) scans")
            } else {
                print("✅ Eyebrow analysis session already exists for these exact scans")
            }
        }
        
        // Final refresh to ensure proper session grouping
        await ScanHistoryService.shared.fetchScanHistory()
    }
    
    private func createBeardAnalysisSession(result: BeardAnalysisResult) async {
        // Wait a moment to ensure scans are properly uploaded
        try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
        
        // Refresh scan history to get the latest scans
        await ScanHistoryService.shared.fetchScanHistory()
        
        let latestScans = Array(ScanHistoryService.shared.scanHistory.prefix(2).reversed())
        if !latestScans.isEmpty {
            // Check if we already have a session for these exact scans
            let latestScanDate = latestScans.first?.createdAt ?? Date()
            let existingSession = ScanHistoryService.shared.analysisSessions.first { session in
                // Check if session has the exact same scans by comparing scan IDs
                let sessionScans = session.scans
                if sessionScans.count == latestScans.count {
                    // Compare scan IDs to ensure they are the exact same scans
                    let sessionScanIds = Set(sessionScans.map { $0.id })
                    let latestScanIds = Set(latestScans.map { $0.id })
                    return sessionScanIds == latestScanIds
                }
                return false
            }
            
            if existingSession == nil {
                // Create beard-specific session with beard analysis results
                let session = AnalysisSession(
                    sessionDate: latestScanDate,
                    scans: latestScans,
                    hairAnalysisResults: nil,
                    eyebrowAnalysisResults: nil,
                    beardAnalysisResults: result,
                    sessionType: .beard
                )
                
                // Add to scan history
                ScanHistoryService.shared.addAnalysisSession(session)
                print("✅ Created new beard analysis session with \(latestScans.count) scans")
            } else {
                print("✅ Beard analysis session already exists for these exact scans")
            }
        }
        
        // Final refresh to ensure proper session grouping
        await ScanHistoryService.shared.fetchScanHistory()
    }
}
