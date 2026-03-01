import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settingsQuery: [AppSettings]
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @State private var showingBudgetGoalEditor = false
    @State private var budgetGoalText = ""
    @State private var showingCurrencyPicker = false
    @State private var showingResetConfirm = false
    @State private var showingBankLinking = false

    private var settings: AppSettings? { settingsQuery.first }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                AdBannerView.standard()

                Form {
                    budgetGoalSection
                    categoriesSection
                    bankAccountsSection
                    currencySection
                    dataSection
                    aboutSection
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showingBudgetGoalEditor) {
                budgetGoalEditor
            }
            .sheet(isPresented: $showingCurrencyPicker) {
                CurrencyPickerView(currentCode: settings?.currencyCode ?? "USD") { code in
                    settings?.currencyCode = code
                }
            }
            .sheet(isPresented: $showingBankLinking) {
                BankLinkingView()
            }
            .confirmationDialog(
                "Reset All Data",
                isPresented: $showingResetConfirm,
                titleVisibility: .visible
            ) {
                Button("Reset Everything", role: .destructive) {
                    resetAllData()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete all transactions, categories, and settings. This cannot be undone.")
            }
        }
    }

    // MARK: - Budget Goal Section

    private var budgetGoalSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Monthly Budget Goal")
                        .font(.subheadline)
                    Text("Your overall monthly spending target")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    budgetGoalText = settings.map { String($0.monthlyBudgetGoal) } ?? "3000"
                    showingBudgetGoalEditor = true
                } label: {
                    Text(formattedGoal)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Monthly budget goal: \(formattedGoal). Tap to edit.")
        } header: {
            Text("Budget")
        }
    }

    // MARK: - Categories Section

    private var categoriesSection: some View {
        Section {
            NavigationLink {
                CategoriesView()
            } label: {
                HStack {
                    Label("Manage Categories", systemImage: "tag.fill")
                    Spacer()
                    Text("\(categories.count)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityLabel("Manage \(categories.count) categories")
        } header: {
            Text("Categories")
        }
    }

    // MARK: - Bank Accounts Section

    private var bankAccountsSection: some View {
        Section {
            Button {
                showingBankLinking = true
            } label: {
                Label("Linked Bank Accounts", systemImage: "building.columns.fill")
                    .foregroundStyle(.primary)
            }
        } header: {
            Text("Bank Accounts")
        } footer: {
            Text("Connect your bank to automatically import transactions.")
        }
    }

    // MARK: - Currency Section

    private var currencySection: some View {
        Section {
            Button {
                showingCurrencyPicker = true
            } label: {
                HStack {
                    Label("Currency", systemImage: "dollarsign.circle.fill")
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(settings?.currencyCode ?? Locale.current.currency?.identifier ?? "USD")
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        } header: {
            Text("Display")
        }
    }

    // MARK: - Data Section

    private var dataSection: some View {
        Section {
            Button(role: .destructive) {
                showingResetConfirm = true
            } label: {
                Label("Reset All Data", systemImage: "trash.fill")
            }
            .accessibilityHint("Permanently deletes all your data")
        } header: {
            Text("Data")
        } footer: {
            Text("Resetting will delete all transactions, categories, and settings permanently.")
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        Section {
            HStack {
                Text("Version")
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                    .foregroundStyle(.secondary)
            }

            Link(destination: URL(string: "https://example.com/privacy")!) {
                HStack {
                    Text("Privacy Policy")
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(.primary)

            Link(destination: URL(string: "https://example.com/terms")!) {
                HStack {
                    Text("Terms of Service")
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(.primary)
        } header: {
            Text("About")
        }
    }

    // MARK: - Budget Goal Editor Sheet

    private var budgetGoalEditor: some View {
        NavigationStack {
            Form {
                Section("Monthly Budget Goal") {
                    HStack {
                        Text(Locale.current.currencySymbol ?? "$")
                            .foregroundStyle(.secondary)
                        TextField("3000.00", text: $budgetGoalText)
                            .keyboardType(.decimalPad)
                            .accessibilityLabel("Budget goal amount")
                    }
                }
            }
            .navigationTitle("Edit Budget Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { showingBudgetGoalEditor = false }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        if let value = Double(budgetGoalText.replacingOccurrences(of: ",", with: ".")) {
                            settings?.monthlyBudgetGoal = value
                        }
                        showingBudgetGoalEditor = false
                    }
                    .fontWeight(.semibold)
                    .disabled(budgetGoalText.isEmpty)
                }
            }
        }
        .presentationDetents([.height(200), .medium])
    }

    // MARK: - Helpers

    private var formattedGoal: String {
        let value = settings?.monthlyBudgetGoal ?? 3000
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.locale = Locale.current
        fmt.maximumFractionDigits = 0
        return fmt.string(from: NSDecimalNumber(value: value)) ?? "\(value)"
    }

    private func resetAllData() {
        do {
            try modelContext.delete(model: Transaction.self)
            try modelContext.delete(model: Category.self)
            try modelContext.delete(model: BudgetLimit.self)
            try modelContext.delete(model: AppSettings.self)
        } catch {
            print("Reset failed: \(error)")
        }
    }
}

// MARK: - CurrencyPickerView

struct CurrencyPickerView: View {
    @Environment(\.dismiss) private var dismiss
    let currentCode: String
    let onSelect: (String) -> Void

    @State private var searchText = ""

    private var filteredCurrencies: [String] {
        let all = Locale.commonISOCurrencyCodes.sorted()
        if searchText.isEmpty { return all }
        return all.filter { $0.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            List(filteredCurrencies, id: \.self) { code in
                Button {
                    onSelect(code)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(code)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(.primary)

                            if let name = Locale.current.localizedString(forCurrencyCode: code) {
                                Text(name)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        if code == currentCode {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.blue)
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search currencies")
            .navigationTitle("Currency")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
