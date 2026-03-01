import Foundation
import SwiftUI

@Observable
final class TransactionViewModel {

    // MARK: - State
    var searchText: String = ""
    var selectedCategoryFilter: UUID? = nil
    var showingExpensesOnly: Bool = false
    var sortOrder: TransactionSortOrder = .dateDescending

    // MARK: - Form State (for AddTransactionView)
    var formAmount: String = ""
    var formNote: String = ""
    var formDate: Date = Date()
    var formCategoryId: UUID? = nil
    var formIsExpense: Bool = true
    var formValidationError: String? = nil

    // MARK: - Filtering

    func filtered(_ transactions: [Transaction]) -> [Transaction] {
        var result = transactions

        if !searchText.isEmpty {
            result = result.filter {
                $0.note.localizedCaseInsensitiveContains(searchText) ||
                ($0.merchantName ?? "").localizedCaseInsensitiveContains(searchText)
            }
        }

        if let catId = selectedCategoryFilter {
            result = result.filter { $0.categoryId == catId }
        }

        if showingExpensesOnly {
            result = result.filter(\.isExpense)
        }

        switch sortOrder {
        case .dateDescending:
            result.sort { $0.date > $1.date }
        case .dateAscending:
            result.sort { $0.date < $1.date }
        case .amountDescending:
            result.sort { $0.amount > $1.amount }
        case .amountAscending:
            result.sort { $0.amount < $1.amount }
        }

        return result
    }

    // MARK: - Grouping by Month

    func groupedByMonth(_ transactions: [Transaction]) -> [(key: String, transactions: [Transaction])] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"

        let sorted = transactions.sorted { $0.date > $1.date }
        let grouped = Dictionary(grouping: sorted) { t in
            formatter.string(from: t.date)
        }

        // Sort groups by most recent first
        let sortedKeys = grouped.keys.sorted { lhs, rhs in
            let lhsDate = formatter.date(from: lhs) ?? .distantPast
            let rhsDate = formatter.date(from: rhs) ?? .distantPast
            return lhsDate > rhsDate
        }

        return sortedKeys.map { key in
            (key: key, transactions: grouped[key] ?? [])
        }
    }

    // MARK: - Form Validation & Creation

    func validateForm() -> Bool {
        formValidationError = nil

        guard let amountValue = Double(formAmount.replacingOccurrences(of: ",", with: ".")),
              amountValue > 0 else {
            formValidationError = "Please enter a valid amount greater than zero."
            return false
        }

        return true
    }

    func buildTransaction() -> Transaction? {
        guard validateForm(),
              let amountValue = Double(formAmount.replacingOccurrences(of: ",", with: ".")) else {
            return nil
        }

        return Transaction(
            amount: amountValue,
            date: formDate,
            note: formNote,
            categoryId: formCategoryId,
            isExpense: formIsExpense
        )
    }

    func resetForm() {
        formAmount = ""
        formNote = ""
        formDate = Date()
        formCategoryId = nil
        formIsExpense = true
        formValidationError = nil
    }

    // MARK: - Summary Helpers

    func totalExpenses(in transactions: [Transaction], for month: Date? = nil) -> Double {
        let filtered = month.map { targetMonth -> [Transaction] in
            let cal = Calendar.current
            let m = cal.component(.month, from: targetMonth)
            let y = cal.component(.year,  from: targetMonth)
            return transactions.filter { t in
                let (tm, ty) = t.monthYear
                return tm == m && ty == y && t.isExpense
            }
        } ?? transactions.filter(\.isExpense)

        return filtered.reduce(0) { $0 + $1.amount }
    }
}

// MARK: - Supporting Types

enum TransactionSortOrder: String, CaseIterable {
    case dateDescending   = "Newest First"
    case dateAscending    = "Oldest First"
    case amountDescending = "Highest Amount"
    case amountAscending  = "Lowest Amount"
}
