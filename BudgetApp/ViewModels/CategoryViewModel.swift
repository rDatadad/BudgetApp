import Foundation
import SwiftUI
import UIKit

@Observable
final class CategoryViewModel {

    // MARK: - Form State (for AddCategoryView)
    var formName: String = ""
    var formIconName: String = "tag.fill"
    var formColorHex: String = "#007AFF"
    var formBudgetLimit: String = ""
    var formValidationError: String? = nil

    // MARK: - Icon Picker State
    var selectedIconIndex: Int = 0

    // MARK: - Available Icons

    static let availableIcons: [String] = [
        "fork.knife", "car.fill", "house.fill", "tv.fill", "heart.fill",
        "bag.fill", "bolt.fill", "square.grid.2x2.fill", "airplane",
        "cart.fill", "creditcard.fill", "gift.fill", "pawprint.fill",
        "book.fill", "graduationcap.fill", "dumbbell.fill", "music.note",
        "gamecontroller.fill", "camera.fill", "laptop", "phone.fill",
        "cup.and.saucer.fill", "pills.fill", "bandage.fill",
        "tag.fill", "star.fill", "clock.fill", "calendar"
    ]

    // MARK: - Available Colors (hex values)

    static let availableColors: [String] = [
        "#FF3B30", "#FF9500", "#FFCC00", "#34C759",
        "#007AFF", "#5856D6", "#AF52DE", "#FF2D55",
        "#8E8E93", "#00C7BE", "#30B0C7", "#32ADE6"
    ]

    // MARK: - Validation & Creation

    func validateForm() -> Bool {
        formValidationError = nil

        let trimmedName = formName.trimmingCharacters(in: .whitespaces)
        if trimmedName.isEmpty {
            formValidationError = "Category name cannot be empty."
            return false
        }
        if trimmedName.count > 30 {
            formValidationError = "Category name must be 30 characters or fewer."
            return false
        }

        if !formBudgetLimit.isEmpty {
            guard let limit = Double(formBudgetLimit.replacingOccurrences(of: ",", with: ".")),
                  limit >= 0 else {
                formValidationError = "Budget limit must be a positive number."
                return false
            }
        }

        return true
    }

    func buildCategory(sortOrder: Int = 0) -> Category? {
        guard validateForm() else { return nil }

        let limit = Double(formBudgetLimit.replacingOccurrences(of: ",", with: ".")) ?? 0
        return Category(
            name: formName.trimmingCharacters(in: .whitespaces),
            iconName: formIconName,
            colorHex: formColorHex,
            budgetLimit: limit,
            sortOrder: sortOrder
        )
    }

    func populate(from category: Category) {
        formName = category.name
        formIconName = category.iconName
        formColorHex = category.colorHex
        formBudgetLimit = category.budgetLimit > 0 ? String(category.budgetLimit) : ""
        selectedIconIndex = Self.availableIcons.firstIndex(of: category.iconName) ?? 0
    }

    func resetForm() {
        formName = ""
        formIconName = "tag.fill"
        formColorHex = "#007AFF"
        formBudgetLimit = ""
        formValidationError = nil
        selectedIconIndex = 0
    }

    // MARK: - Spending Progress

    func spentFraction(
        categoryId: UUID,
        limit: Double,
        transactions: [Transaction]
    ) -> Double {
        guard limit > 0 else { return 0 }
        let cal = Calendar.current
        let now = Date()
        let m = cal.component(.month, from: now)
        let y = cal.component(.year,  from: now)

        let total = transactions
            .filter { t in
                t.categoryId == categoryId &&
                t.isExpense &&
                t.monthYear.month == m &&
                t.monthYear.year == y
            }
            .reduce(0) { $0 + $1.amount }

        return min(1.0, total / limit)
    }

    func totalSpent(
        categoryId: UUID,
        transactions: [Transaction]
    ) -> Double {
        let cal = Calendar.current
        let now = Date()
        let m = cal.component(.month, from: now)
        let y = cal.component(.year,  from: now)

        return transactions
            .filter { t in
                t.categoryId == categoryId &&
                t.isExpense &&
                t.monthYear.month == m &&
                t.monthYear.year == y
            }
            .reduce(0) { $0 + $1.amount }
    }
}

// MARK: - Color Helper

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let scanner = Scanner(string: hex)
        var int: UInt64 = 0
        scanner.scanHexInt64(&int)

        let r, g, b: Double
        switch hex.count {
        case 6:
            r = Double((int >> 16) & 0xFF) / 255
            g = Double((int >> 8)  & 0xFF) / 255
            b = Double(int & 0xFF)          / 255
        default:
            r = 1; g = 1; b = 1
        }
        self.init(red: r, green: g, blue: b)
    }

    var hexString: String {
        guard let components = UIColor(self).cgColor.components, components.count >= 3 else {
            return "#000000"
        }
        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
