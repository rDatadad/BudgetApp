import Foundation
import SwiftUI

@Observable
final class DashboardViewModel {

    // MARK: - Published State
    var totalSpentThisMonth: Double = 0
    var totalIncomeThisMonth: Double = 0
    var monthlyBudgetGoal: Double = 3000
    var recentTransactions: [Transaction] = []
    var spendingByCategory: [(category: Category, total: Double)] = []
    var linkedBankAccounts: [LinkedBankAccount] = []

    // MARK: - Computed

    var budgetRemaining: Double {
        max(0, monthlyBudgetGoal - totalSpentThisMonth)
    }

    var budgetUsedFraction: Double {
        guard monthlyBudgetGoal > 0 else { return 0 }
        return min(1.0, totalSpentThisMonth / monthlyBudgetGoal)
    }

    var isOverBudget: Bool {
        totalSpentThisMonth > monthlyBudgetGoal
    }

    var budgetStatusColor: Color {
        switch budgetUsedFraction {
        case ..<0.7:  return .green
        case ..<0.9:  return .orange
        default:      return .red
        }
    }

    // MARK: - Data Loading

    func load(transactions: [Transaction], categories: [Category], settings: AppSettings?) {
        if let settings {
            monthlyBudgetGoal = settings.monthlyBudgetGoal
        }

        let cal = Calendar.current
        let now = Date()
        let currentMonth = cal.component(.month, from: now)
        let currentYear  = cal.component(.year,  from: now)

        let thisMonthTransactions = transactions.filter { t in
            let (m, y) = t.monthYear
            return m == currentMonth && y == currentYear
        }

        totalSpentThisMonth = thisMonthTransactions
            .filter(\.isExpense)
            .reduce(0) { $0 + $1.amount }

        totalIncomeThisMonth = thisMonthTransactions
            .filter { !$0.isExpense }
            .reduce(0) { $0 + $1.amount }

        recentTransactions = Array(
            transactions
                .sorted { $0.date > $1.date }
                .prefix(5)
        )

        // Aggregate spending by category for current month
        let categoryMap = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
        var totals: [UUID: Double] = [:]
        for t in thisMonthTransactions where t.isExpense {
            if let catId = t.categoryId {
                totals[catId, default: 0] += t.amount
            }
        }
        spendingByCategory = totals
            .compactMap { (catId, total) -> (Category, Double)? in
                guard let cat = categoryMap[catId] else { return nil }
                return (cat, total)
            }
            .sorted { $0.1 > $1.1 }
    }
}

// MARK: - Supporting Types

struct LinkedBankAccount: Identifiable {
    let id: UUID
    let institutionName: String
    let accountMask: String   // Last 4 digits
    let accountType: String
}
