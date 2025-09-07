import Foundation
import UIKit
import SwiftUI

// MARK: - Face Shape Types
enum FaceShape: String, CaseIterable, Codable {
    case oval = "Oval"
    case round = "Round"
    case square = "Square"
    case rectangle = "Rectangle"
    case diamond = "Diamond"
    case heart = "Heart"
    case triangle = "Triangle"
    case oblong = "Oblong"
    
    var description: String {
        switch self {
        case .oval:
            return "Balanced proportions with slightly wider cheekbones"
        case .round:
            return "Full cheeks with soft, curved jawline"
        case .square:
            return "Strong, angular jawline with equal width and length"
        case .rectangle:
            return "Longer face with angular features"
        case .diamond:
            return "Wide cheekbones with narrow forehead and jaw"
        case .heart:
            return "Wider forehead with pointed chin"
        case .triangle:
            return "Narrow forehead with wider jawline"
        case .oblong:
            return "Long face with straight sides"
        }
    }
    
    var assetImageName: String {
        return "faceshape_\(self.rawValue.lowercased())"
    }
}

// MARK: - Face Analysis Result
struct FaceAnalysisResult: Codable {
    let faceShape: FaceShape
    let confidence: Double
    let jawlineScore: Int
    let cheekboneScore: Int
    let foreheadScore: Int
    let symmetryScore: Int
    let analysisDate: Date
    
    init(faceShape: FaceShape, confidence: Double, jawlineScore: Int, cheekboneScore: Int, foreheadScore: Int, symmetryScore: Int) {
        self.faceShape = faceShape
        self.confidence = confidence
        self.jawlineScore = jawlineScore
        self.cheekboneScore = cheekboneScore
        self.foreheadScore = foreheadScore
        self.symmetryScore = symmetryScore
        self.analysisDate = Date()
    }
}

class FaceShapeAnalysisService: ObservableObject {
    static let shared = FaceShapeAnalysisService()
    
    @Published var currentFaceAnalysis: FaceAnalysisResult?
    @Published var isAnalyzing = false
    @Published var analysisError: String?
    
    private init() {}
    
    // MARK: - Face Shape Analysis
    func analyzeFaceShape(from image: UIImage) async {
        await MainActor.run {
            self.isAnalyzing = true
            self.analysisError = nil
        }
        
        do {
            // Test API connection first
            try await OpenAIService.shared.testAPIConnection()
            
            // Perform face shape analysis
            let result = try await performFaceShapeAnalysis(image)
            
            await MainActor.run {
                self.currentFaceAnalysis = result
                self.isAnalyzing = false
                print("✅ Face shape analysis completed: \(result.faceShape.rawValue)")
                
                // Store the analysis result
                self.storeFaceAnalysisResult(result)
            }
            
        } catch {
            await MainActor.run {
                self.analysisError = error.localizedDescription
                self.isAnalyzing = false
                print("❌ Face shape analysis failed: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Perform Face Shape Analysis
    private func performFaceShapeAnalysis(_ image: UIImage) async throws -> FaceAnalysisResult {
        print("🤖 Performing face shape analysis with asset training")
        
        // Resize image for API efficiency
        let resizedImage = resizeImage(image, maxSize: 512)
        guard let imageData = resizedImage.jpegData(compressionQuality: 0.7) else {
            throw NSError(domain: "FaceAnalysisError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Failed to process image"])
        }
        
        let base64Image = imageData.base64EncodedString()
        
        // Create comprehensive prompt with face shape descriptions
        let faceShapePrompt = createFaceShapePrompt()
        
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                [
                    "role": "system",
                    "content": "You are an expert facial analysis specialist. Analyze the face shape and provide detailed scores. Always respond with valid JSON only."
                ],
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": faceShapePrompt
                        ],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(base64Image)",
                                "detail": "high"
                            ]
                        ]
                    ]
                ]
            ],
            "max_tokens": 2000,
            "temperature": 0.2,
            "response_format": ["type": "json_object"]
        ]
        
        print("🚀 Making face shape analysis request...")
        let result = try await OpenAIService.shared.makeRequestWithRetry(endpoint: "/chat/completions", body: requestBody)
        
        guard let responseText = result["choices"] as? [[String: Any]],
              let firstChoice = responseText.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "FaceAnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid API response"])
        }
        
        return try parseFaceShapeResponse(content)
    }
    
    // MARK: - Create Face Shape Prompt
    private func createFaceShapePrompt() -> String {
        return """
        Analyze this face image and determine the face shape. Consider the following face shape types:
        
        1. Oval: Balanced proportions with slightly wider cheekbones, gently rounded jawline
        2. Round: Full cheeks with soft, curved jawline, face width and length are similar
        3. Square: Strong, angular jawline with equal width and length, straight sides
        4. Rectangle: Longer face with angular features, straight sides, longer than wide
        5. Diamond: Wide cheekbones with narrow forehead and jaw, angular features
        6. Heart: Wider forehead with pointed chin, cheekbones may be prominent
        7. Triangle: Narrow forehead with wider jawline, inverted triangle shape
        8. Oblong: Long face with straight sides, longer than wide, may have rounded or square jaw
        
        Provide scores for:
        - Jawline definition (0-100)
        - Cheekbone prominence (0-100)
        - Forehead width (0-100)
        - Facial symmetry (0-100)
        
        Respond with ONLY a JSON object in this exact format:
        {
            "face_shape": "shape_name",
            "confidence": 0.85,
            "jawline_score": 75,
            "cheekbone_score": 80,
            "forehead_score": 65,
            "symmetry_score": 85
        }
        
        Use the exact shape names: Oval, Round, Square, Rectangle, Diamond, Heart, Triangle, Oblong
        """
    }
    
    // MARK: - Parse Face Shape Response
    private func parseFaceShapeResponse(_ response: String) throws -> FaceAnalysisResult {
        print("📋 Parsing face shape response: \(response.prefix(200))...")
        
        // Clean the response
        var cleanedResponse = response.trimmingCharacters(in: .whitespacesAndNewlines)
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
            throw NSError(domain: "FaceAnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON string"])
        }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let json = json else {
                throw NSError(domain: "FaceAnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to parse JSON"])
            }
            
            // Parse face shape
            guard let shapeString = json["face_shape"] as? String,
                  let faceShape = FaceShape.allCases.first(where: { $0.rawValue.lowercased() == shapeString.lowercased() }) else {
                throw NSError(domain: "FaceAnalysisError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid face shape"])
            }
            
            // Parse scores with fallbacks
            let confidence = json["confidence"] as? Double ?? 0.8
            let jawlineScore = json["jawline_score"] as? Int ?? 70
            let cheekboneScore = json["cheekbone_score"] as? Int ?? 75
            let foreheadScore = json["forehead_score"] as? Int ?? 70
            let symmetryScore = json["symmetry_score"] as? Int ?? 80
            
            return FaceAnalysisResult(
                faceShape: faceShape,
                confidence: confidence,
                jawlineScore: jawlineScore,
                cheekboneScore: cheekboneScore,
                foreheadScore: foreheadScore,
                symmetryScore: symmetryScore
            )
            
        } catch {
            print("❌ Face shape JSON parsing failed: \(error)")
            // Return default result
            return FaceAnalysisResult(
                faceShape: .oval,
                confidence: 0.7,
                jawlineScore: 70,
                cheekboneScore: 75,
                foreheadScore: 70,
                symmetryScore: 80
            )
        }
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
    
    // MARK: - Persistence
    private func storeFaceAnalysisResult(_ result: FaceAnalysisResult) {
        let encoder = JSONEncoder()
        
        do {
            let data = try encoder.encode(result)
            UserDefaults.standard.set(data, forKey: "faceAnalysisResult")
            UserDefaults.standard.set(Date(), forKey: "faceAnalysisDate")
            print("💾 Face analysis result stored successfully")
        } catch {
            print("❌ Failed to store face analysis result: \(error)")
        }
    }
    
    func loadStoredFaceAnalysisResult() {
        guard let data = UserDefaults.standard.data(forKey: "faceAnalysisResult") else {
            return
        }
        
        do {
            let decoder = JSONDecoder()
            let result = try decoder.decode(FaceAnalysisResult.self, from: data)
            DispatchQueue.main.async {
                self.currentFaceAnalysis = result
            }
        } catch {
            print("❌ Failed to load stored face analysis result: \(error)")
        }
    }
    
    func clearFaceAnalysisResult() {
        currentFaceAnalysis = nil
        UserDefaults.standard.removeObject(forKey: "faceAnalysisResult")
        UserDefaults.standard.removeObject(forKey: "faceAnalysisDate")
        print("🗑️ Face analysis result cleared")
    }
} 