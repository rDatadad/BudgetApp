import Foundation
import SwiftData

@Model
final class Transaction {
    var id: UUID
    var amount: Double          // Stored as positive value; sign determined by type
    var date: Date
    var note: String
    var categoryId: UUID?
    var isExpense: Bool         // true = expense, false = income
    var isFromBank: Bool
    var bankTransactionId: String?
    var merchantName: String?

    init(
        id: UUID = UUID(),
        amount: Double,
        date: Date = Date(),
        note: String = "",
        categoryId: UUID? = nil,
        isExpense: Bool = true,
        isFromBank: Bool = false,
        bankTransactionId: String? = nil,
        merchantName: String? = nil
    ) {
        self.id = id
        self.amount = amount
        self.date = date
        self.note = note
        self.categoryId = categoryId
        self.isExpense = isExpense
        self.isFromBank = isFromBank
        self.bankTransactionId = bankTransactionId
        self.merchantName = merchantName
    }
}

// MARK: - Computed Properties

extension Transaction {
    /// The signed amount: negative for expenses, positive for income
    var signedAmount: Double {
        isExpense ? -amount : amount
    }

    /// Formatted display amount using the device locale
    var formattedAmount: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale.current
        return formatter.string(from: NSDecimalNumber(value: amount)) ?? "\(amount)"
    }

    /// Returns the month/year components of this transaction's date
    var monthYear: (month: Int, year: Int) {
        let cal = Calendar.current
        return (cal.component(.month, from: date), cal.component(.year, from: date))
    }
}

// MARK: - Sample Data

extension Transaction {
    static func makeSamples(categories: [Category]) -> [Transaction] {
        let now = Date()
        let cal = Calendar.current
        let categoryMap = Dictionary(uniqueKeysWithValues: categories.map { ($0.name, $0.id) })

        func daysAgo(_ n: Int) -> Date {
            cal.date(byAdding: .day, value: -n, to: now) ?? now
        }

        return [
            Transaction(amount: 58.40,  date: daysAgo(0),  note: "Grocery run",       categoryId: categoryMap["Food"],          isExpense: true),
            Transaction(amount: 12.50,  date: daysAgo(1),  note: "Bus pass",          categoryId: categoryMap["Transport"],     isExpense: true),
            Transaction(amount: 1500.0, date: daysAgo(2),  note: "Monthly rent",      categoryId: categoryMap["Housing"],      isExpense: true),
            Transaction(amount: 14.99,  date: daysAgo(3),  note: "Streaming service", categoryId: categoryMap["Entertainment"], isExpense: true),
            Transaction(amount: 45.00,  date: daysAgo(5),  note: "Pharmacy",          categoryId: categoryMap["Health"],       isExpense: true),
            Transaction(amount: 89.95,  date: daysAgo(6),  note: "New shoes",         categoryId: categoryMap["Shopping"],     isExpense: true),
            Transaction(amount: 120.00, date: daysAgo(7),  note: "Electric bill",     categoryId: categoryMap["Utilities"],    isExpense: true),
            Transaction(amount: 32.00,  date: daysAgo(8),  note: "Dinner out",        categoryId: categoryMap["Food"],         isExpense: true),
            Transaction(amount: 2500.0, date: daysAgo(10), note: "Paycheck",          categoryId: nil,                         isExpense: false),
            Transaction(amount: 22.00,  date: daysAgo(12), note: "Taxi",              categoryId: categoryMap["Transport"],    isExpense: true)
        ]
    }
}
