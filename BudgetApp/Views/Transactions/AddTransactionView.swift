import SwiftUI
import SwiftData

// MARK: - AddTransactionView

struct AddTransactionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var categories: [Category]

    @State private var viewModel = TransactionViewModel()

    var body: some View {
        NavigationStack {
            AddTransactionForm(
                viewModel: viewModel,
                categories: categories,
                onSave: saveTransaction,
                onCancel: { dismiss() }
            )
            .navigationTitle("Add Transaction")
        }
    }

    private func saveTransaction() {
        guard let transaction = viewModel.buildTransaction() else { return }
        modelContext.insert(transaction)
        viewModel.resetForm()
        dismiss()
    }
}

// MARK: - AddTransactionForm (shared between Add and Edit)

struct AddTransactionForm: View {
    @Bindable var viewModel: TransactionViewModel
    let categories: [Category]
    let onSave: () -> Void
    let onCancel: () -> Void

    @FocusState private var amountFieldFocused: Bool

    var body: some View {
        Form {
            // Type toggle
            Section {
                Picker("Type", selection: $viewModel.formIsExpense) {
                    Text("Expense").tag(true)
                    Text("Income").tag(false)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                .padding(.vertical, 4)
            }

            // Amount
            Section("Amount") {
                HStack {
                    Text(Locale.current.currencySymbol ?? "$")
                        .foregroundStyle(.secondary)
                        .font(.headline)

                    TextField("0.00", text: $viewModel.formAmount)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .focused($amountFieldFocused)
                        .accessibilityLabel("Transaction amount")
                }
            }

            // Details
            Section("Details") {
                DatePicker(
                    "Date",
                    selection: $viewModel.formDate,
                    displayedComponents: [.date]
                )
                .accessibilityLabel("Transaction date")

                TextField("Note (optional)", text: $viewModel.formNote)
                    .accessibilityLabel("Transaction note")
            }

            // Category picker
            Section("Category") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        // "None" chip
                        CategoryChip(
                            iconName: "tag.slash",
                            name: "None",
                            color: .secondary,
                            isSelected: viewModel.formCategoryId == nil
                        ) {
                            viewModel.formCategoryId = nil
                        }

                        ForEach(categories) { cat in
                            CategoryChip(
                                iconName: cat.iconName,
                                name: cat.name,
                                color: Color(hex: cat.colorHex),
                                isSelected: viewModel.formCategoryId == cat.id
                            ) {
                                viewModel.formCategoryId = cat.id
                            }
                        }
                    }
                    .padding(.horizontal, 2)
                    .padding(.vertical, 4)
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
            }

            // Validation error
            if let error = viewModel.formValidationError {
                Section {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .font(.callout)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel", action: onCancel)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Save") { onSave() }
                    .fontWeight(.semibold)
                    .disabled(viewModel.formAmount.isEmpty)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { amountFieldFocused = false }
            }
        }
        .onAppear {
            amountFieldFocused = true
        }
    }
}

// MARK: - CategoryChip

private struct CategoryChip: View {
    let iconName: String
    let name: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .fill(isSelected ? color : Color(.systemFill))
                        .frame(width: 44, height: 44)

                    Image(systemName: iconName)
                        .font(.system(size: 18))
                        .foregroundStyle(isSelected ? .white : color)
                }

                Text(name)
                    .font(.caption2)
                    .foregroundStyle(isSelected ? color : .secondary)
                    .lineLimit(1)
                    .frame(width: 56)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name) category\(isSelected ? ", selected" : "")")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
