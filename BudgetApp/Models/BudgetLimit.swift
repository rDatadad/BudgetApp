import Foundation
import SwiftData

@Model
final class BudgetLimit {
    var id: UUID
    var categoryId: UUID
    var monthlyLimit: Double
    var month: Int      // 1–12
    var year: Int

    init(
        id: UUID = UUID(),
        categoryId: UUID,
        monthlyLimit: Double,
        month: Int,
        year: Int
    ) {
        self.id = id
        self.categoryId = categoryId
        self.monthlyLimit = monthlyLimit
        self.month = month
        self.year = year
    }
}

// MARK: - Convenience

extension BudgetLimit {
    /// Returns a BudgetLimit representing the current calendar month
    static func forCurrentMonth(categoryId: UUID, limit: Double) -> BudgetLimit {
        let cal = Calendar.current
        let now = Date()
        return BudgetLimit(
            categoryId: categoryId,
            monthlyLimit: limit,
            month: cal.component(.month, from: now),
            year: cal.component(.year, from: now)
        )
    }
}

// MARK: - AppSettings (lightweight key-value store via SwiftData)

@Model
final class AppSettings {
    var id: UUID
    var currencyCode: String        // e.g. "USD", "EUR"
    var hasSeededDefaultData: Bool
    var monthlyBudgetGoal: Double   // Overall monthly budget cap; 0 = not set

    init(
        id: UUID = UUID(),
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        hasSeededDefaultData: Bool = false,
        monthlyBudgetGoal: Double = 3000.0
    ) {
        self.id = id
        self.currencyCode = currencyCode
        self.hasSeededDefaultData = hasSeededDefaultData
        self.monthlyBudgetGoal = monthlyBudgetGoal
    }
}
