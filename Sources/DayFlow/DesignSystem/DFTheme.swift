import SwiftUI
import UIKit

extension Color {
    static let dfAccent = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0.60, green: 0.73, blue: 0.82, alpha: 1)
        }
        return UIColor(red: 0.23, green: 0.37, blue: 0.48, alpha: 1)
    })

    static let dfBackground = Color(uiColor: .systemGroupedBackground)
    static let dfCard = Color(uiColor: .secondarySystemGroupedBackground)
    static let dfField = Color(uiColor: .tertiarySystemGroupedBackground)
}

extension View {
    func dfCard() -> some View {
        self
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.dfCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

enum DFAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
