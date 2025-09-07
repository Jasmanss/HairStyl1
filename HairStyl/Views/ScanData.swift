import Foundation

struct ScanData: Identifiable {
    let id = UUID()
    let date: Date
    let hairType: String
    let healthScore: Int
    let notes: String
    let duration: String
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}
