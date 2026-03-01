import SwiftUI
import SwiftData

struct AddCategoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var existingCategories: [Category]

    var editingCategory: Category? = nil

    @State private var viewModel = CategoryViewModel()
    @State private var selectedColor: Color = Color(hex: "#007AFF")

    private var isEditing: Bool { editingCategory != nil }
    private var navigationTitle: String { isEditing ? "Edit Category" : "New Category" }

    var body: some View {
        NavigationStack {
            Form {
                // Preview
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 8) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(selectedColor.opacity(0.15))
                                    .frame(width: 64, height: 64)

                                Image(systemName: viewModel.formIconName)
                                    .font(.system(size: 28))
                                    .foregroundStyle(selectedColor)
                            }

                            Text(viewModel.formName.isEmpty ? "Category Name" : viewModel.formName)
                                .font(.headline)
                                .foregroundStyle(viewModel.formName.isEmpty ? .secondary : .primary)
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                    .padding(.vertical, 8)
                }

                // Name
                Section("Name") {
                    TextField("e.g. Groceries", text: $viewModel.formName)
                        .accessibilityLabel("Category name")
                }

                // Icon picker
                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 12) {
                        ForEach(CategoryViewModel.availableIcons, id: \.self) { icon in
                            Button {
                                viewModel.formIconName = icon
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(viewModel.formIconName == icon
                                              ? selectedColor.opacity(0.2)
                                              : Color(.systemFill))
                                        .frame(width: 40, height: 40)

                                    Image(systemName: icon)
                                        .font(.system(size: 18))
                                        .foregroundStyle(viewModel.formIconName == icon
                                                         ? selectedColor
                                                         : .secondary)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Icon: \(icon)\(viewModel.formIconName == icon ? ", selected" : "")")
                        }
                    }
                    .padding(.vertical, 4)
                }

                // Color picker
                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(CategoryViewModel.availableColors, id: \.self) { hexColor in
                            let color = Color(hex: hexColor)
                            Button {
                                selectedColor = color
                                viewModel.formColorHex = hexColor
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(color)
                                        .frame(width: 36, height: 36)

                                    if viewModel.formColorHex == hexColor {
                                        Image(systemName: "checkmark")
                                            .font(.caption)
                                            .fontWeight(.bold)
                                            .foregroundStyle(.white)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Color \(hexColor)\(viewModel.formColorHex == hexColor ? ", selected" : "")")
                        }
                    }
                    .padding(.vertical, 4)
                }

                // Budget limit
                Section("Monthly Budget Limit") {
                    HStack {
                        Text(Locale.current.currencySymbol ?? "$")
                            .foregroundStyle(.secondary)
                        TextField("No limit", text: $viewModel.formBudgetLimit)
                            .keyboardType(.decimalPad)
                            .accessibilityLabel("Monthly budget limit")
                    }

                    if !viewModel.formBudgetLimit.isEmpty {
                        HStack {
                            Image(systemName: "info.circle")
                                .foregroundStyle(.blue)
                                .font(.caption)
                            Text("You'll see a warning when you approach this limit.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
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
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(viewModel.formName.isEmpty)
                }
            }
            .onAppear {
                if let cat = editingCategory {
                    viewModel.populate(from: cat)
                    selectedColor = Color(hex: cat.colorHex)
                }
            }
        }
    }

    // MARK: - Save

    private func save() {
        guard viewModel.validateForm() else { return }

        if let cat = editingCategory {
            // Update existing
            cat.name        = viewModel.formName.trimmingCharacters(in: .whitespaces)
            cat.iconName    = viewModel.formIconName
            cat.colorHex    = viewModel.formColorHex
            cat.budgetLimit = Double(viewModel.formBudgetLimit.replacingOccurrences(of: ",", with: ".")) ?? 0
        } else {
            // Check for duplicate name
            let name = viewModel.formName.trimmingCharacters(in: .whitespaces)
            if existingCategories.contains(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
                viewModel.formValidationError = "A category with this name already exists."
                return
            }

            let sortOrder = existingCategories.count
            if let newCategory = viewModel.buildCategory(sortOrder: sortOrder) {
                modelContext.insert(newCategory)
            }
        }

        dismiss()
    }
}
