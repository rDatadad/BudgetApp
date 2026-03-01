import SwiftUI
import SwiftData

struct TransactionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .reverse) private var allTransactions: [Transaction]
    @Query private var categories: [Category]

    @State private var viewModel = TransactionViewModel()
    @State private var showingAddTransaction = false
    @State private var transactionToDelete: Transaction? = nil
    @State private var transactionToEdit: Transaction? = nil
    @State private var showingDeleteConfirm = false
    @State private var showingFilterSheet = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                AdBannerView.standard()

                // Summary bar
                if !filteredTransactions.isEmpty {
                    summaryBar
                }

                Group {
                    if filteredTransactions.isEmpty {
                        emptyStateView
                    } else {
                        transactionsList
                    }
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Search transactions")
            .navigationTitle("Transactions")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    filterButton
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddTransaction = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add transaction")
                }
            }
            .sheet(isPresented: $showingAddTransaction) {
                AddTransactionView()
            }
            .sheet(isPresented: $showingFilterSheet) {
                filterSheet
            }
            .sheet(item: $transactionToEdit) { transaction in
                EditTransactionView(transaction: transaction)
            }
            .confirmationDialog(
                "Delete Transaction",
                isPresented: $showingDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    if let t = transactionToDelete {
                        modelContext.delete(t)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This action cannot be undone.")
            }
        }
    }

    // MARK: - Summary Bar

    private var summaryBar: some View {
        HStack(spacing: 16) {
            Label {
                Text("Out: \(formatted(totalExpenses))")
                    .font(.caption)
                    .fontWeight(.medium)
            } icon: {
                Image(systemName: "arrow.up.circle.fill")
                    .foregroundStyle(.red)
            }

            Spacer()

            Label {
                Text("In: \(formatted(totalIncome))")
                    .font(.caption)
                    .fontWeight(.medium)
            } icon: {
                Image(systemName: "arrow.down.circle.fill")
                    .foregroundStyle(.green)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(.systemGroupedBackground))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Total expenses: \(formatted(totalExpenses)), Total income: \(formatted(totalIncome))")
    }

    // MARK: - Transactions List

    private var transactionsList: some View {
        List {
            ForEach(groupedTransactions, id: \.key) { group in
                Section(group.key) {
                    ForEach(group.transactions) { transaction in
                        NavigationLink {
                            TransactionDetailView(
                                transaction: transaction,
                                categories: categories
                            )
                        } label: {
                            TransactionRowView(
                                transaction: transaction,
                                category: categories.first { $0.id == transaction.categoryId }
                            )
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                transactionToDelete = transaction
                                showingDeleteConfirm = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                transactionToEdit = transaction
                            } label: {
                                Label("Edit", systemImage: "pencil")
                            }
                            .tint(.blue)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label(
                viewModel.searchText.isEmpty ? "No Transactions" : "No Results",
                systemImage: viewModel.searchText.isEmpty ? "tray" : "magnifyingglass"
            )
        } description: {
            Text(viewModel.searchText.isEmpty
                ? "Tap + to add your first transaction or link a bank account to import them automatically."
                : "Try a different search term or clear your filters.")
        } actions: {
            if viewModel.searchText.isEmpty {
                Button("Add Transaction") {
                    showingAddTransaction = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    // MARK: - Filter Button

    private var filterButton: some View {
        Button {
            showingFilterSheet = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                if viewModel.selectedCategoryFilter != nil || viewModel.showingExpensesOnly {
                    Circle()
                        .fill(.blue)
                        .frame(width: 6, height: 6)
                }
            }
        }
        .accessibilityLabel(filterAccessibilityLabel)
    }

    private var filterAccessibilityLabel: String {
        var parts: [String] = ["Filter transactions"]
        if viewModel.selectedCategoryFilter != nil { parts.append("Category filter active") }
        if viewModel.showingExpensesOnly { parts.append("Expenses only") }
        return parts.joined(separator: ". ")
    }

    // MARK: - Filter Sheet

    private var filterSheet: some View {
        NavigationStack {
            Form {
                Section("Type") {
                    Toggle("Expenses Only", isOn: $viewModel.showingExpensesOnly)
                }

                Section("Category") {
                    Button("All Categories") {
                        viewModel.selectedCategoryFilter = nil
                    }
                    .foregroundStyle(viewModel.selectedCategoryFilter == nil ? .blue : .primary)
                    .fontWeight(viewModel.selectedCategoryFilter == nil ? .semibold : .regular)

                    ForEach(categories) { cat in
                        Button {
                            viewModel.selectedCategoryFilter = cat.id
                        } label: {
                            HStack {
                                Image(systemName: cat.iconName)
                                    .foregroundStyle(Color(hex: cat.colorHex))
                                    .frame(width: 24)
                                Text(cat.name)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if viewModel.selectedCategoryFilter == cat.id {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                    }
                }

                Section("Sort By") {
                    ForEach(TransactionSortOrder.allCases, id: \.rawValue) { order in
                        Button {
                            viewModel.sortOrder = order
                        } label: {
                            HStack {
                                Text(order.rawValue)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if viewModel.sortOrder == order {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { showingFilterSheet = false }
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Reset") {
                        viewModel.selectedCategoryFilter = nil
                        viewModel.showingExpensesOnly = false
                        viewModel.sortOrder = .dateDescending
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Computed

    private var filteredTransactions: [Transaction] {
        viewModel.filtered(allTransactions)
    }

    private var groupedTransactions: [(key: String, transactions: [Transaction])] {
        viewModel.groupedByMonth(filteredTransactions)
    }

    private var totalExpenses: Double {
        filteredTransactions.filter(\.isExpense).reduce(0) { $0 + $1.amount }
    }

    private var totalIncome: Double {
        filteredTransactions.filter { !$0.isExpense }.reduce(0) { $0 + $1.amount }
    }

    private func formatted(_ value: Double) -> String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.locale = Locale.current
        return fmt.string(from: NSDecimalNumber(value: value)) ?? "\(value)"
    }
}

// MARK: - TransactionDetailView

struct TransactionDetailView: View {
    let transaction: Transaction
    let categories: [Category]

    private var category: Category? {
        categories.first { $0.id == transaction.categoryId }
    }

    var body: some View {
        List {
            Section {
                HStack {
                    Text("Amount")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(transaction.isExpense ? "-\(transaction.formattedAmount)" : "+\(transaction.formattedAmount)")
                        .fontWeight(.semibold)
                        .foregroundStyle(transaction.isExpense ? .red : .green)
                }
                HStack {
                    Text("Type")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(transaction.isExpense ? "Expense" : "Income")
                }
                HStack {
                    Text("Date")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(transaction.date, style: .date)
                }
                if let cat = category {
                    HStack {
                        Text("Category")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Label(cat.name, systemImage: cat.iconName)
                            .foregroundStyle(Color(hex: cat.colorHex))
                    }
                }
                if !transaction.note.isEmpty {
                    HStack(alignment: .top) {
                        Text("Note")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(transaction.note)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }

            if transaction.isFromBank {
                Section("Bank Import") {
                    HStack {
                        Text("Source")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Label("Imported from bank", systemImage: "building.columns.fill")
                            .font(.caption)
                    }
                    if let bankId = transaction.bankTransactionId {
                        HStack {
                            Text("Transaction ID")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(bankId)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Transaction")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - EditTransactionView

struct EditTransactionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var categories: [Category]

    let transaction: Transaction
    @State private var viewModel = TransactionViewModel()

    var body: some View {
        NavigationStack {
            AddTransactionForm(
                viewModel: viewModel,
                categories: categories,
                onSave: {
                    transaction.amount     = Double(viewModel.formAmount.replacingOccurrences(of: ",", with: ".")) ?? transaction.amount
                    transaction.note       = viewModel.formNote
                    transaction.date       = viewModel.formDate
                    transaction.categoryId = viewModel.formCategoryId
                    transaction.isExpense  = viewModel.formIsExpense
                    dismiss()
                },
                onCancel: { dismiss() }
            )
            .navigationTitle("Edit Transaction")
        }
        .onAppear {
            viewModel.formAmount     = String(transaction.amount)
            viewModel.formNote       = transaction.note
            viewModel.formDate       = transaction.date
            viewModel.formCategoryId = transaction.categoryId
            viewModel.formIsExpense  = transaction.isExpense
        }
    }
}
