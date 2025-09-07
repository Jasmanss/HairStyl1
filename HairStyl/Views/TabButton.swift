import SwiftUI

public struct TabButton: View {
    let iconName: String
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    public init(iconName: String, title: String, isSelected: Bool, action: @escaping () -> Void) {
        self.iconName = iconName
        self.title = title
        self.isSelected = isSelected
        self.action = action
    }
    
    public var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: iconName)
                    .font(.system(size: 20))
                    .foregroundColor(isSelected ? .black : .gray)
                
                Text(title)
                    .font(.system(size: 12))
                    .foregroundColor(isSelected ? .black : .gray)
            }
            .frame(maxWidth: .infinity)
        }
    }
} 