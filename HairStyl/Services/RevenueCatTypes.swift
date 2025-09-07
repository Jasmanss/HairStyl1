import Foundation

// MARK: - Result Types
enum PurchaseResult {
    case success
    case cancelled
    case failed(Error)
}

enum RestoreResult {
    case success
    case nothingToRestore
    case failed(Error)
}

// MARK: - Custom Errors
enum RevenueCatError: LocalizedError {
    case purchaseNotActive
    case noPackagesAvailable
    case invalidConfiguration
    
    var errorDescription: String? {
        switch self {
        case .purchaseNotActive:
            return "Purchase completed but subscription is not active"
        case .noPackagesAvailable:
            return "No subscription packages available"
        case .invalidConfiguration:
            return "RevenueCat configuration is invalid"
        }
    }
}

// MARK: - Mock Package for Testing
#if DEBUG
struct MockPackage {
    let productID: String
    let price: String
    let title: String
    let description: String
    
    init(productID: String, price: String, title: String, description: String = "") {
        self.productID = productID
        self.price = price
        self.title = title
        self.description = description
    }
}
#endif 