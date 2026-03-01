import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var transactions: [Transaction]
    @Query private var categories: [Category]
    @Query private var settingsQuery: [AppSettings]

    @State private var viewModel = DashboardViewModel()
    @State private var showingBankLinking = false
    @State private var showingAddTransaction = false

    private var settings: AppSettings? { settingsQuery.first }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                AdBannerView.standard()

                ScrollView {
                    VStack(spacing: 20) {
                        budgetSummaryCard
                        topCategoriesSection
                        recentTransactionsSection
                        bankLinkButton
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle("Dashboard")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddTransaction = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("Add transaction")
                }
            }
            .sheet(isPresented: $showingAddTransaction) {
                AddTransactionView()
            }
            .sheet(isPresented: $showingBankLinking) {
                BankLinkingView()
            }
            .onAppear { reload() }
            .onChange(of: transactions) { reload() }
            .onChange(of: categories)   { reload() }
        }
    }

    // MARK: - Budget Summary Card

    private var budgetSummaryCard: some View {
        VStack(spacing: 16) {
            // Month header
            Text(currentMonthTitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Large spend number
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(formatted(viewModel.totalSpentThisMonth))
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(viewModel.isOverBudget ? .red : .primary)
                    .accessibilityLabel("Total spent this month: \(formatted(viewModel.totalSpentThisMonth))")

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("of \(formatted(viewModel.monthlyBudgetGoal))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(viewModel.isOverBudget ? "Over budget" : "\(formatted(viewModel.budgetRemaining)) left")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(viewModel.isOverBudget ? .red : .green)
                }
            }

            // Progress bar
            VStack(alignment: .leading, spacing: 4) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color(.systemFill))
                            .frame(height: 10)

                        RoundedRectangle(cornerRadius: 6)
                            .fill(viewModel.budgetStatusColor)
                            .frame(
                                width: geo.size.width * viewModel.budgetUsedFraction,
                                height: 10
                            )
                            .animation(.easeInOut(duration: 0.4), value: viewModel.budgetUsedFraction)
                    }
                }
                .frame(height: 10)
                .accessibilityLabel("Budget used: \(Int(viewModel.budgetUsedFraction * 100)) percent")
                .accessibilityValue(viewModel.isOverBudget ? "Over budget" : "On track")

                HStack {
                    Text("\(Int(viewModel.budgetUsedFraction * 100))% used")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if viewModel.totalIncomeThisMonth > 0 {
                        Text("Income: \(formatted(viewModel.totalIncomeThisMonth))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemBackground))
        )
    }

    // MARK: - Top Categories

    private var topCategoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Top Categories")
                .font(.headline)

            if viewModel.spendingByCategory.isEmpty {
                Text("No spending recorded this month.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 10) {
                    ForEach(viewModel.spendingByCategory.prefix(4), id: \.category.id) { item in
                        CategorySpendingRow(
                            category: item.category,
                            amount: item.total,
                            total: viewModel.totalSpentThisMonth
                        )
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemBackground))
        )
    }

    // MARK: - Recent Transactions

    private var recentTransactionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Transactions")
                    .font(.headline)
                Spacer()
                NavigationLink("See All") {
                    TransactionsView()
                }
                .font(.subheadline)
            }

            if viewModel.recentTransactions.isEmpty {
                emptyTransactionsState
            } else {
                VStack(spacing: 0) {
                    ForEach(viewModel.recentTransactions) { transaction in
                        TransactionRowView(
                            transaction: transaction,
                            category: categories.first { $0.id == transaction.categoryId }
                        )

                        if transaction.id != viewModel.recentTransactions.last?.id {
                            Divider().padding(.leading, 52)
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemBackground))
        )
    }

    private var emptyTransactionsState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)

            Text("No transactions yet")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button("Add Your First Transaction") {
                showingAddTransaction = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    // MARK: - Bank Link CTA

    private var bankLinkButton: some View {
        Button {
            showingBankLinking = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "building.columns.fill")
                    .font(.title3)
                    .foregroundStyle(.blue)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Link Bank Account")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                    Text("Automatically import transactions")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemBackground))
            )
        }
        .accessibilityHint("Opens the bank account linking flow")
    }

    // MARK: - Helpers

    private func reload() {
        viewModel.load(
            transactions: transactions,
            categories: categories,
            settings: settings
        )
    }

    private var currentMonthTitle: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MMMM yyyy"
        return fmt.string(from: Date())
    }

    private func formatted(_ value: Double) -> String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.locale = Locale.current
        return fmt.string(from: NSDecimalNumber(value: value)) ?? "\(value)"
    }
}

// MARK: - CategorySpendingRow

private struct CategorySpendingRow: View {
    let category: Category
    let amount: Double
    let total: Double

    private var fraction: Double {
        guard total > 0 else { return 0 }
        return min(1.0, amount / total)
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: category.iconName)
                    .frame(width: 20)
                    .foregroundStyle(Color(hex: category.colorHex))

                Text(category.name)
                    .font(.subheadline)

                Spacer()

                Text(formattedAmount)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(.systemFill))
                        .frame(height: 6)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: category.colorHex))
                        .frame(width: geo.size.width * fraction, height: 6)
                }
            }
            .frame(height: 6)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(category.name): \(formattedAmount), \(Int(fraction * 100)) percent of total spending")
    }

    private var formattedAmount: String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.locale = Locale.current
        return fmt.string(from: NSDecimalNumber(value: amount)) ?? "\(amount)"
    }
}

// MARK: - TransactionRowView (shared component)

struct TransactionRowView: View {
    let transaction: Transaction
    let category: Category?

    var body: some View {
        HStack(spacing: 12) {
            // Category icon
            ZStack {
                Circle()
                    .fill(iconBackgroundColor)
                    .frame(width: 40, height: 40)

                Image(systemName: iconName)
                    .font(.system(size: 16))
                    .foregroundStyle(iconColor)
            }

            // Description
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.note.isEmpty ? (category?.name ?? "Transaction") : transaction.note)
                    .font(.subheadline)
                    .lineLimit(1)

                Text(transaction.date, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Amount
            Text(transaction.isExpense ? "-\(transaction.formattedAmount)" : "+\(transaction.formattedAmount)")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(transaction.isExpense ? .primary : .green)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
    }

    private var iconName: String {
        if let cat = category { return cat.iconName }
        return transaction.isExpense ? "minus.circle.fill" : "plus.circle.fill"
    }

    private var iconColor: Color {
        if let cat = category { return Color(hex: cat.colorHex) }
        return transaction.isExpense ? .red : .green
    }

    private var iconBackgroundColor: Color {
        iconColor.opacity(0.15)
    }

    private var accessibilityDescription: String {
        let direction = transaction.isExpense ? "Expense" : "Income"
        let label = transaction.note.isEmpty ? (category?.name ?? "Transaction") : transaction.note
        let dateStr = transaction.date.formatted(date: .abbreviated, time: .omitted)
        return "\(direction): \(label), \(transaction.formattedAmount), \(dateStr)"
    }
}
