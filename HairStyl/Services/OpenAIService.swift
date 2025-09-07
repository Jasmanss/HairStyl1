import Foundation
import UIKit

class OpenAIService {
    static let shared = OpenAIService()
    
    // IMPORTANT: Replace with your actual API key
    // Get your API key from: https://platform.openai.com/api-keys
    private let apiKey = "YOUR_OPENAI_API_KEY_HERE"
    private let baseURL = "https://api.openai.com/v1"
    
    // Rate limiting properties
    private var lastRequestTime: Date = Date.distantPast
    private let minRequestInterval: TimeInterval = 0.5 // Reduced from 2.0 seconds for faster processing
    private let maxRetries = 2 // Reduced from 3 for faster processing
    private let baseRetryDelay: TimeInterval = 1.0 // Reduced from 2.0 for faster processing
    
    private init() {}
    
    // MARK: - Rate Limiting Helper
    private func waitForRateLimit() async {
        let timeSinceLastRequest = Date().timeIntervalSince(lastRequestTime)
        if timeSinceLastRequest < minRequestInterval {
            let waitTime = minRequestInterval - timeSinceLastRequest
            print("⏳ Rate limiting: waiting \(String(format: "%.1f", waitTime)) seconds")
            try? await Task.sleep(nanoseconds: UInt64(waitTime * 1_000_000_000))
        }
        lastRequestTime = Date()
    }
    
    // MARK: - Retry Logic
    func makeRequestWithRetry(endpoint: String, body: [String: Any]) async throws -> [String: Any] {
        var lastError: Error?
        
        for attempt in 1...maxRetries {
            do {
                // Wait for rate limit before each attempt
                await waitForRateLimit()
                
                print("🔄 Attempt \(attempt)/\(maxRetries) for \(endpoint)")
                return try await makeOpenAIRequest(endpoint: endpoint, body: body)
                
            } catch let error as NSError {
                lastError = error
                
                // Check if it's a rate limit error (429)
                if error.code == 429 {
                    let retryDelay = baseRetryDelay * pow(2.0, Double(attempt - 1))
                    print("⏳ Rate limit hit, waiting \(String(format: "%.1f", retryDelay)) seconds")
                    try? await Task.sleep(nanoseconds: UInt64(retryDelay * 1_000_000_000))
                    continue
                }
                
                // Check if it's an invalid API key error (401)
                if error.code == 401 {
                    print("❌ Invalid API key - please check your OpenAI API key")
                    throw NSError(domain: "OpenAIError", code: 401, userInfo: [NSLocalizedDescriptionKey: "Invalid API key. Please check your OpenAI API key in OpenAIService.swift"])
                }
                
                // For other errors, retry with backoff
                if attempt < maxRetries {
                    let retryDelay = baseRetryDelay * Double(attempt)
                    print("⏳ Error occurred, retrying in \(String(format: "%.1f", retryDelay)) seconds")
                    try? await Task.sleep(nanoseconds: UInt64(retryDelay * 1_000_000_000))
                    continue
                }
                
                throw error
            }
        }
        
        // If we get here, all retries failed
        print("❌ All \(maxRetries) attempts failed")
        throw lastError ?? NSError(domain: "OpenAIError", code: 500, userInfo: [NSLocalizedDescriptionKey: "All retry attempts failed"])
    }
    
    // MARK: - Test API Connection
    func testAPIConnection() async throws {
        print("🧪 Testing OpenAI API connection...")
        
        let testBody: [String: Any] = [
            "model": "gpt-4o-mini",  // Use gpt-4o-mini for testing
            "messages": [
                [
                    "role": "user",
                    "content": "Say 'Hello, API is working!'"
                ]
            ],
            "max_tokens": 50,
            "temperature": 0.0
        ]
        
        do {
            let result = try await makeOpenAIRequest(endpoint: "/chat/completions", body: testBody)
            
            guard let responseText = result["choices"] as? [[String: Any]],
                  let firstChoice = responseText.first,
                  let message = firstChoice["message"] as? [String: Any],
                  let content = message["content"] as? String else {
                throw NSError(domain: "OpenAIError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid test response format"])
            }
            
            print("✅ API test successful: \(content)")
        } catch {
            print("❌ API test failed: \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - Make OpenAI Request
    func makeOpenAIRequest(endpoint: String, body: [String: Any]) async throws -> [String: Any] {
        guard let url = URL(string: baseURL + endpoint) else {
            throw NSError(domain: "OpenAIError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            print("📤 Request body size: \(request.httpBody?.count ?? 0) bytes")
        } catch {
            throw NSError(domain: "OpenAIError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Failed to serialize request body: \(error.localizedDescription)"])
        }
        
        print("🌐 Making request to: \(url)")
        
        do {
            // Create a URLSession with timeout configuration
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 30.0 // Reduced from 60.0 for faster processing
            config.timeoutIntervalForResource = 60.0 // Reduced from 120.0 for faster processing
            let session = URLSession(configuration: config)
            
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NSError(domain: "OpenAIError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
            }
            
            print("📡 Response status: \(httpResponse.statusCode)")
            
            if httpResponse.statusCode != 200 {
                let errorString = String(data: data, encoding: .utf8) ?? "Unknown error"
                print("❌ OpenAI API Error: \(httpResponse.statusCode) - \(errorString)")
                
                // Parse error message if possible
                if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let error = errorJson["error"] as? [String: Any],
                   let message = error["message"] as? String {
                    throw NSError(domain: "OpenAIError", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: message])
                }
                
                throw NSError(domain: "OpenAIError", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: errorString])
            }
            
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                // Try to log the raw response for debugging
                let rawResponse = String(data: data, encoding: .utf8) ?? "Unable to decode"
                print("❌ Raw response: \(rawResponse)")
                throw NSError(domain: "OpenAIError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON response"])
            }
            
            return json
            
        } catch {
            print("❌ Network error: \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - Simplified Hair Analysis (Backup)
    func analyzeHairImages(_ images: [UIImage]) async throws -> HairAnalysisResult {
        print("🤖 Starting basic hair analysis for \(images.count) images")
        
        guard !images.isEmpty else {
            throw NSError(domain: "OpenAIError", code: 400, userInfo: [NSLocalizedDescriptionKey: "No images provided"])
        }
        
        // Use only first image for basic analysis
        guard let firstImage = images.first else {
            throw NSError(domain: "OpenAIError", code: 400, userInfo: [NSLocalizedDescriptionKey: "No valid images"])
        }
        
        // Resize and compress image
        let resizedImage = resizeImage(firstImage, to: CGSize(width: 384, height: 384))
        guard let imageData = resizedImage.jpegData(compressionQuality: 0.6) else {
            throw NSError(domain: "OpenAIError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Failed to process image"])
        }
        
        let base64Image = imageData.base64EncodedString()
        print("📸 Image converted to base64")
        
        // Simplified prompt
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": """
                            Analyze this hair image and respond with ONLY valid JSON:
                            {
                                "hairType": {"value": "Straight", "insight": "Hair appears straight"},
                                "porosity": {"value": "Medium", "insight": "Normal porosity"},
                                "hairHealth": {"value": 70, "insight": "Good health"},
                                "hairDensity": {"value": 65, "insight": "Moderate density"},
                                "hairlineRecession": {"value": 10, "insight": "Minimal recession"},
                                "crownThinning": {"value": 5, "insight": "No thinning"},
                                "hairThickness": {"value": 60, "insight": "Medium thickness"},
                                "scalpCondition": {"value": 75, "insight": "Healthy scalp"}
                            }
                            """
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
        
        print("🚀 Sending basic analysis request")
        
        let result = try await makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "OpenAIError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
        }
        
        print("🤖 AI Response received")
        return try parseHairAnalysisResponse(content)
    }
    
    // MARK: - Response Parsing
    private func parseHairAnalysisResponse(_ response: String) throws -> HairAnalysisResult {
        print("🔍 Parsing AI response...")
        
        // Clean the response
        var cleanedResponse = response.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove markdown if present
        cleanedResponse = cleanedResponse
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Extract JSON
        if let jsonStart = cleanedResponse.firstIndex(of: "{"),
           let jsonEnd = cleanedResponse.lastIndex(of: "}") {
            cleanedResponse = String(cleanedResponse[jsonStart...jsonEnd])
        }
        
        guard let data = cleanedResponse.data(using: .utf8) else {
            throw NSError(domain: "OpenAIError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to convert JSON string to data"])
        }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let json = json else {
                throw NSError(domain: "OpenAIError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to parse JSON response"])
            }
            
            return try HairAnalysisResult(from: json)
        } catch {
            print("❌ JSON parsing error: \(error)")
            // Return default result if parsing fails
            return HairAnalysisResult.defaultResult()
        }
    }
    
    // MARK: - Image Processing
    private func resizeImage(_ image: UIImage, to size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

// MARK: - Hair Analysis Result Model
struct HairAnalysisResult: Codable {
    let hairType: AnalysisItem
    let porosity: AnalysisItem
    let hairHealth: AnalysisItem
    let hairDensity: AnalysisItem
    let hairlineRecession: AnalysisItem
    let crownThinning: AnalysisItem
    let hairThickness: AnalysisItem
    let scalpCondition: AnalysisItem
    
    init(hairType: AnalysisItem, porosity: AnalysisItem, hairHealth: AnalysisItem, hairDensity: AnalysisItem,
         hairlineRecession: AnalysisItem, crownThinning: AnalysisItem, hairThickness: AnalysisItem, scalpCondition: AnalysisItem) {
        self.hairType = hairType
        self.porosity = porosity
        self.hairHealth = hairHealth
        self.hairDensity = hairDensity
        self.hairlineRecession = hairlineRecession
        self.crownThinning = crownThinning
        self.hairThickness = hairThickness
        self.scalpCondition = scalpCondition
    }
    
    init(from json: [String: Any]) throws {
        // Try both naming conventions for compatibility
        let hairTypeData = json["hairType"] as? [String: Any] ?? json["hair_type"] as? [String: Any]
        let porosityData = json["porosity"] as? [String: Any]
        let hairHealthData = json["hairHealth"] as? [String: Any] ?? json["hair_health"] as? [String: Any]
        let hairDensityData = json["hairDensity"] as? [String: Any] ?? json["hair_density"] as? [String: Any]
        let hairlineRecessionData = json["hairlineRecession"] as? [String: Any] ?? json["hairline_recession"] as? [String: Any]
        let crownThinningData = json["crownThinning"] as? [String: Any] ?? json["crown_thinning"] as? [String: Any]
        let hairThicknessData = json["hairThickness"] as? [String: Any] ?? json["hair_thickness"] as? [String: Any]
        let scalpConditionData = json["scalpCondition"] as? [String: Any] ?? json["scalp_condition"] as? [String: Any]
        
        // Parse with fallbacks
        self.hairType = try AnalysisItem(from: hairTypeData, isLabel: true, fallback: ("Straight", "Unable to determine hair type"))
        self.porosity = try AnalysisItem(from: porosityData, isLabel: true, fallback: ("Medium", "Unable to determine porosity"))
        self.hairHealth = try AnalysisItem(from: hairHealthData, isLabel: false, fallback: ("70", "Good overall health"))
        self.hairDensity = try AnalysisItem(from: hairDensityData, isLabel: false, fallback: ("65", "Moderate density"))
        self.hairlineRecession = try AnalysisItem(from: hairlineRecessionData, isLabel: false, fallback: ("10", "Minimal recession"))
        self.crownThinning = try AnalysisItem(from: crownThinningData, isLabel: false, fallback: ("5", "No significant thinning"))
        self.hairThickness = try AnalysisItem(from: hairThicknessData, isLabel: false, fallback: ("60", "Medium thickness"))
        self.scalpCondition = try AnalysisItem(from: scalpConditionData, isLabel: false, fallback: ("75", "Healthy scalp"))
    }
    
    static func defaultResult() -> HairAnalysisResult {
        return HairAnalysisResult(
            hairType: AnalysisItem(value: "Straight", insight: "Default - analysis pending", numericValue: nil),
            porosity: AnalysisItem(value: "Medium", insight: "Default - analysis pending", numericValue: nil),
            hairHealth: AnalysisItem(value: "70", insight: "Default - good overall health", numericValue: 70),
            hairDensity: AnalysisItem(value: "65", insight: "Default - moderate density", numericValue: 65),
            hairlineRecession: AnalysisItem(value: "10", insight: "Default - minimal recession", numericValue: 10),
            crownThinning: AnalysisItem(value: "5", insight: "Default - no significant thinning", numericValue: 5),
            hairThickness: AnalysisItem(value: "60", insight: "Default - medium thickness", numericValue: 60),
            scalpCondition: AnalysisItem(value: "75", insight: "Default - healthy scalp", numericValue: 75)
        )
    }
}

struct AnalysisItem: Codable {
    let value: String
    let insight: String
    let numericValue: Int?
    
    init(value: String, insight: String, numericValue: Int?) {
        self.value = value
        self.insight = insight
        self.numericValue = numericValue
    }
    
    init(from json: [String: Any]?, isLabel: Bool, fallback: (String, String)) throws {
        guard let json = json else {
            self.value = fallback.0
            self.insight = fallback.1
            self.numericValue = isLabel ? nil : Int(fallback.0)
            return
        }
        
        // Parse value
        if let stringValue = json["value"] as? String {
            self.value = stringValue
        } else if let intValue = json["value"] as? Int {
            self.value = String(intValue)
        } else if let doubleValue = json["value"] as? Double {
            self.value = String(Int(doubleValue))
        } else {
            self.value = fallback.0
        }
        
        // Parse insight
        self.insight = json["insight"] as? String ?? fallback.1
        
        // Parse numeric value
        if isLabel {
            self.numericValue = nil
        } else {
            if let numValue = json["value"] as? Int {
                self.numericValue = numValue
            } else if let doubleValue = json["value"] as? Double {
                self.numericValue = Int(doubleValue)
            } else if let stringValue = json["value"] as? String, let intValue = Int(stringValue) {
                self.numericValue = intValue
            } else {
                self.numericValue = Int(fallback.0) ?? 0
            }
        }
    }
}
