import SwiftUI
import SwiftData

struct CategoriesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var categories: [Category]
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]

    @State private var viewModel = CategoryViewModel()
    @State private var showingAddCategory = false
    @State private var categoryToEdit: Category? = nil
    @State private var categoryToDelete: Category? = nil
    @State private var showingDeleteConfirm = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                AdBannerView.standard()

                if categories.isEmpty {
                    emptyStateView
                } else {
                    categoriesList
                }
            }
            .navigationTitle("Categories")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        viewModel.resetForm()
                        showingAddCategory = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add category")
                }
            }
            .sheet(isPresented: $showingAddCategory) {
                AddCategoryView()
            }
            .sheet(item: $categoryToEdit) { cat in
                AddCategoryView(editingCategory: cat)
            }
            .confirmationDialog(
                "Delete Category",
                isPresented: $showingDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    if let cat = categoryToDelete {
                        modelContext.delete(cat)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Transactions in this category will not be deleted but will become uncategorized.")
            }
        }
    }

    // MARK: - Categories List

    private var categoriesList: some View {
        List {
            ForEach(categories) { category in
                CategoryRow(
                    category: category,
                    spent: viewModel.totalSpent(categoryId: category.id, transactions: transactions),
                    spentFraction: viewModel.spentFraction(
                        categoryId: category.id,
                        limit: category.budgetLimit,
                        transactions: transactions
                    )
                )
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        categoryToDelete = category
                        showingDeleteConfirm = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }

                    Button {
                        viewModel.populate(from: category)
                        categoryToEdit = category
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    .tint(.blue)
                }
                .accessibilityActions {
                    Button("Edit \(category.name)") {
                        viewModel.populate(from: category)
                        categoryToEdit = category
                    }
                    Button("Delete \(category.name)", role: .destructive) {
                        categoryToDelete = category
                        showingDeleteConfirm = true
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("No Categories", systemImage: "tag.slash")
        } description: {
            Text("Add categories to organize your transactions and set budget limits.")
        } actions: {
            Button("Add Category") {
                viewModel.resetForm()
                showingAddCategory = true
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

// MARK: - CategoryRow

private struct CategoryRow: View {
    let category: Category
    let spent: Double
    let spentFraction: Double

    private var isOverBudget: Bool {
        category.budgetLimit > 0 && spent > category.budgetLimit
    }

    var body: some View {
        HStack(spacing: 14) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(hex: category.colorHex).opacity(0.15))
                    .frame(width: 44, height: 44)

                Image(systemName: category.iconName)
                    .font(.system(size: 20))
                    .foregroundStyle(Color(hex: category.colorHex))
            }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(category.name)
                        .font(.subheadline)
                        .fontWeight(.medium)

                    if isOverBudget {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                if category.budgetLimit > 0 {
                    // Budget progress bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color(.systemFill))
                                .frame(height: 5)

                            RoundedRectangle(cornerRadius: 3)
                                .fill(isOverBudget ? Color.red : Color(hex: category.colorHex))
                                .frame(width: geo.size.width * spentFraction, height: 5)
                        }
                    }
                    .frame(height: 5)

                    HStack {
                        Text("\(formattedAmount(spent)) of \(formattedAmount(category.budgetLimit))")
                            .font(.caption)
                            .foregroundStyle(isOverBudget ? .red : .secondary)
                        Spacer()
                        if isOverBudget {
                            Text("Over by \(formattedAmount(spent - category.budgetLimit))")
                                .font(.caption)
                                .foregroundStyle(.red)
                                .fontWeight(.medium)
                        }
                    }
                } else {
                    Text(spent > 0 ? "Spent \(formattedAmount(spent)) this month" : "No budget limit set")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var accessibilityLabel: String {
        var parts = [category.name]
        if category.budgetLimit > 0 {
            parts.append("Budget: \(formattedAmount(category.budgetLimit))")
            parts.append("Spent: \(formattedAmount(spent))")
            if isOverBudget {
                parts.append("Over budget by \(formattedAmount(spent - category.budgetLimit))")
            }
        } else {
            parts.append("No budget limit")
        }
        return parts.joined(separator: ". ")
    }

    private func formattedAmount(_ value: Double) -> String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.locale = Locale.current
        return fmt.string(from: NSDecimalNumber(value: value)) ?? "\(value)"
    }
}
