import Foundation

// MARK: - Eyebrow Analysis Result Model
struct EyebrowAnalysisResult: Codable {
    let browDensity: AnalysisItem
    let browShape: AnalysisItem
    let symmetry: AnalysisItem
    let hairHealth: AnalysisItem
    let browLength: AnalysisItem
    let archHeight: AnalysisItem
    
    init(browDensity: AnalysisItem, browShape: AnalysisItem, symmetry: AnalysisItem,
         hairHealth: AnalysisItem, browLength: AnalysisItem, archHeight: AnalysisItem) {
        self.browDensity = browDensity
        self.browShape = browShape
        self.symmetry = symmetry
        self.hairHealth = hairHealth
        self.browLength = browLength
        self.archHeight = archHeight
    }
    
    init(from json: [String: Any]) throws {
        // Try both naming conventions for compatibility
        let browDensityData = json["browDensity"] as? [String: Any] ?? json["brow_density"] as? [String: Any]
        let browShapeData = json["browShape"] as? [String: Any] ?? json["brow_shape"] as? [String: Any]
        let symmetryData = json["symmetry"] as? [String: Any]
        let hairHealthData = json["hairHealth"] as? [String: Any] ?? json["hair_health"] as? [String: Any]
        let browLengthData = json["browLength"] as? [String: Any] ?? json["brow_length"] as? [String: Any]
        let archHeightData = json["archHeight"] as? [String: Any] ?? json["arch_height"] as? [String: Any]
        
        // Parse with fallbacks
        self.browDensity = try AnalysisItem(from: browDensityData, isLabel: false, fallback: ("70", "Moderate density"))
        self.browShape = try AnalysisItem(from: browShapeData, isLabel: true, fallback: ("Medium", "Medium eyebrow shape"))
        self.symmetry = try AnalysisItem(from: symmetryData, isLabel: false, fallback: ("75", "Good symmetry"))
        self.hairHealth = try AnalysisItem(from: hairHealthData, isLabel: false, fallback: ("80", "Healthy eyebrow hair"))
        self.browLength = try AnalysisItem(from: browLengthData, isLabel: true, fallback: ("Medium", "Medium length"))
        self.archHeight = try AnalysisItem(from: archHeightData, isLabel: false, fallback: ("65", "Moderate arch height"))
    }
    
    static func defaultResult() -> EyebrowAnalysisResult {
        return EyebrowAnalysisResult(
            browDensity: AnalysisItem(value: "70", insight: "Moderate eyebrow density", numericValue: 70),
            browShape: AnalysisItem(value: "Medium", insight: "Medium eyebrow shape", numericValue: nil),
            symmetry: AnalysisItem(value: "75", insight: "Good eyebrow symmetry", numericValue: 75),
            hairHealth: AnalysisItem(value: "80", insight: "Healthy eyebrow hair", numericValue: 80),
            browLength: AnalysisItem(value: "Medium", insight: "Medium eyebrow length", numericValue: nil),
            archHeight: AnalysisItem(value: "65", insight: "Moderate arch height", numericValue: 65)
        )
    }
}

// MARK: - Beard Analysis Result Model
struct BeardAnalysisResult: Codable {
    let coverage: AnalysisItem
    let texture: AnalysisItem
    let density: AnalysisItem
    let health: AnalysisItem
    let growthPattern: AnalysisItem
    let mustache: AnalysisItem
    
    init(coverage: AnalysisItem, texture: AnalysisItem, density: AnalysisItem,
         health: AnalysisItem, growthPattern: AnalysisItem, mustache: AnalysisItem) {
        self.coverage = coverage
        self.texture = texture
        self.density = density
        self.health = health
        self.growthPattern = growthPattern
        self.mustache = mustache
    }
    
    init(from json: [String: Any]) throws {
        // Try both naming conventions for compatibility
        let coverageData = json["coverage"] as? [String: Any]
        let textureData = json["texture"] as? [String: Any]
        let densityData = json["density"] as? [String: Any]
        let healthData = json["health"] as? [String: Any]
        let growthPatternData = json["growthPattern"] as? [String: Any] ?? json["growth_pattern"] as? [String: Any]
        let mustacheData = json["mustache"] as? [String: Any]
        
        // Parse with fallbacks
        self.coverage = try AnalysisItem(from: coverageData, isLabel: false, fallback: ("70", "Moderate coverage"))
        self.texture = try AnalysisItem(from: textureData, isLabel: true, fallback: ("Medium", "Medium beard texture"))
        self.density = try AnalysisItem(from: densityData, isLabel: false, fallback: ("70", "Moderate density"))
        self.health = try AnalysisItem(from: healthData, isLabel: false, fallback: ("75", "Good beard health"))
        self.growthPattern = try AnalysisItem(from: growthPatternData, isLabel: true, fallback: ("Even", "Even growth pattern"))
        self.mustache = try AnalysisItem(from: mustacheData, isLabel: false, fallback: ("70", "Moderate mustache"))
    }
    
    static func defaultResult() -> BeardAnalysisResult {
        return BeardAnalysisResult(
            coverage: AnalysisItem(value: "70", insight: "Moderate beard coverage", numericValue: 70),
            texture: AnalysisItem(value: "Medium", insight: "Medium beard texture", numericValue: nil),
            density: AnalysisItem(value: "70", insight: "Moderate beard density", numericValue: 70),
            health: AnalysisItem(value: "75", insight: "Good beard health", numericValue: 75),
            growthPattern: AnalysisItem(value: "Even", insight: "Even growth pattern", numericValue: nil),
            mustache: AnalysisItem(value: "70", insight: "Moderate mustache fullness", numericValue: 70)
        )
    }
}
