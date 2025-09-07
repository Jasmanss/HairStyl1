import SwiftUI

struct Result: Identifiable {
    let id = UUID()
    let title: String
    let value: String
    let description: String
    let color: Color
}

public struct ImprovedResultsView: View {
    let results: [Result]
    
    public init(results: [[String: String]]) {
        self.results = results.map { dict in
            Result(
                title: dict["title"] ?? "",
                value: dict["value"] ?? "",
                description: dict["description"] ?? "",
                color: Color.black // Default color, you can customize this based on your needs
            )
        }
    }
    
    public var body: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 20),
                GridItem(.flexible(), spacing: 20)
            ], spacing: 20) {
                ForEach(results) { result in
                    ResultCardView(
                        title: result.title,
                        value: result.value,
                        description: result.description,
                        color: result.color
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }
}

struct ResultCardView: View {
    let title: String
    let value: String
    let description: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.gray)
            
            Text(value)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(color)
            
            Text(description)
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .lineLimit(2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
        )
    }
} 