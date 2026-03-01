import Foundation
import SwiftData

@Model
final class Category {
    var id: UUID
    var name: String
    var iconName: String      // SF Symbol name
    var colorHex: String      // Hex color string e.g. "#FF5733"
    var budgetLimit: Double   // Monthly budget limit; 0 means no limit set
    var sortOrder: Int
    var isDefault: Bool

    init(
        id: UUID = UUID(),
        name: String,
        iconName: String,
        colorHex: String,
        budgetLimit: Double = 0,
        sortOrder: Int = 0,
        isDefault: Bool = false
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.colorHex = colorHex
        self.budgetLimit = budgetLimit
        self.sortOrder = sortOrder
        self.isDefault = isDefault
    }
}

// MARK: - Default Categories

extension Category {
    static let defaults: [(name: String, icon: String, color: String)] = [
        ("Food",          "fork.knife",           "#FF3B30"),
        ("Transport",     "car.fill",             "#007AFF"),
        ("Housing",       "house.fill",           "#34C759"),
        ("Entertainment", "tv.fill",              "#AF52DE"),
        ("Health",        "heart.fill",           "#FF2D55"),
        ("Shopping",      "bag.fill",             "#FF9500"),
        ("Utilities",     "bolt.fill",            "#FFCC00"),
        ("Other",         "square.grid.2x2.fill", "#8E8E93")
    ]

    static func makeDefaults() -> [Category] {
        defaults.enumerated().map { index, item in
            Category(
                name: item.name,
                iconName: item.icon,
                colorHex: item.color,
                sortOrder: index,
                isDefault: true
            )
        }
    }
}
