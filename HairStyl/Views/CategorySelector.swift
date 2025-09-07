import SwiftUI

public struct CategorySelector: View {
    @Binding var selectedCategory: Int
    let categories = ["Hair", "Eyebrows", "Beard"]
    
    public init(selectedCategory: Binding<Int>) {
        self._selectedCategory = selectedCategory
    }
    
    public var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<categories.count, id: \.self) { index in
                Button(action: {
                    withAnimation {
                        selectedCategory = index
                    }
                }) {
                    Text(categories[index])
                        .font(.system(size: 16, weight: .medium))
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .foregroundColor(selectedCategory == index ? .white : .gray)
                }
                .background(
                    selectedCategory == index ?
                        RoundedRectangle(cornerRadius: 8)
                        .fill(Color.black)
                        : nil
                )
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.black.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.black.opacity(0.1), lineWidth: 1)
        )
        .padding(.horizontal, 20)
    }
} 