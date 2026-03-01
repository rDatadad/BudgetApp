import SwiftUI
import SwiftData
import Charts

// MARK: - ChartsView

struct ChartsView: View {
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @State private var selectedTab: ChartTab = .byCategory
    // chartAngleSelection requires Binding<Double?> — stores the raw angle value
    @State private var selectedAngle: Double? = nil

    /// Resolves the selected chart angle back to the matching category item
    private var selectedSlice: CategoryChartItem? {
        guard let angle = selectedAngle else { return nil }
        var cumulativeAngle: Double = 0
        let total = categoryData.reduce(0) { $0 + $1.total }
        guard total > 0 else { return nil }
        for item in categoryData {
            cumulativeAngle += (item.total / total) * 360
            if angle <= cumulativeAngle { return item }
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                AdBannerView.standard()

                Picker("Chart Type", selection: $selectedTab) {
                    ForEach(ChartTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding()

                ScrollView {
                    VStack(spacing: 24) {
                        switch selectedTab {
                        case .byCategory:
                            categoryPieChartSection
                            categoryBreakdownList
                        case .monthlyTrend:
                            monthlyBarChartSection
                            monthlyBreakdownList
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Charts")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: - Pie Chart Section

    private var categoryPieChartSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Spending by Category")
                    .font(.headline)
                Text(currentMonthTitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if categoryData.isEmpty {
                emptyChartView(message: "No expenses recorded this month")
            } else {
                Chart(categoryData, id: \.categoryId) { item in
                    SectorMark(
                        angle: .value("Amount", item.total),
                        innerRadius: .ratio(0.55),
                        angularInset: 2
                    )
                    .foregroundStyle(item.color)
                    .opacity(selectedSlice == nil || selectedSlice?.categoryId == item.categoryId ? 1.0 : 0.35)
                    .cornerRadius(4)
                }
                .frame(height: 260)
                .chartBackground { _ in
                    // Center label
                    if let selected = selectedSlice {
                        VStack(spacing: 4) {
                            Image(systemName: selected.iconName)
                                .font(.title2)
                                .foregroundStyle(selected.color)
                            Text(selected.categoryName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(formattedAmount(selected.total))
                                .font(.headline)
                        }
                    } else {
                        VStack(spacing: 4) {
                            Text("Total")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(formattedAmount(categoryData.reduce(0) { $0 + $1.total }))
                                .font(.headline)
                        }
                    }
                }
                .chartAngleSelection(value: $selectedAngle)
                .accessibilityLabel("Pie chart showing spending by category this month")
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
    }

    // MARK: - Category Breakdown List

    private var categoryBreakdownList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Category Details")
                .font(.headline)

            ForEach(categoryData, id: \.categoryId) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        if selectedSlice?.categoryId == item.categoryId {
                            selectedAngle = nil
                        } else {
                            // Select this slice by jumping to a representative angle
                            var cumulativeAngle: Double = 0
                            let total = categoryData.reduce(0) { $0 + $1.total }
                            for d in categoryData {
                                let sliceAngle = total > 0 ? (d.total / total) * 360 : 0
                                if d.categoryId == item.categoryId {
                                    selectedAngle = cumulativeAngle + sliceAngle / 2
                                    break
                                }
                                cumulativeAngle += sliceAngle
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(item.color.opacity(0.15))
                                .frame(width: 36, height: 36)
                            Image(systemName: item.iconName)
                                .font(.system(size: 16))
                                .foregroundStyle(item.color)
                        }

                        Text(item.categoryName)
                            .font(.subheadline)
                            .foregroundStyle(.primary)

                        Spacer()

                        VStack(alignment: .trailing, spacing: 2) {
                            Text(formattedAmount(item.total))
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(.primary)
                            Text("\(item.percentage)%")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)

                if item.categoryId != categoryData.last?.categoryId {
                    Divider().padding(.leading, 48)
                }
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
    }

    // MARK: - Monthly Bar Chart Section

    private var monthlyBarChartSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Monthly Spending Trend")
                    .font(.headline)
                Text("Last 6 months")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if monthlyData.isEmpty {
                emptyChartView(message: "No transaction data available")
            } else {
                Chart(monthlyData, id: \.label) { item in
                    BarMark(
                        x: .value("Month", item.label),
                        y: .value("Amount", item.expenses)
                    )
                    .foregroundStyle(Color.blue.gradient)
                    .cornerRadius(6)
                    .annotation(position: .top, alignment: .center) {
                        if item.expenses > 0 {
                            Text(compactAmount(item.expenses))
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(height: 220)
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let amount = value.as(Double.self) {
                                Text(compactAmount(amount))
                                    .font(.caption2)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks { value in
                        AxisValueLabel()
                            .font(.caption2)
                    }
                }
                .accessibilityLabel("Bar chart showing monthly spending over the last 6 months")
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
    }

    // MARK: - Monthly Breakdown List

    private var monthlyBreakdownList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Month Details")
                .font(.headline)

            ForEach(monthlyData.reversed(), id: \.label) { item in
                HStack {
                    Text(item.label)
                        .font(.subheadline)

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.caption2)
                                .foregroundStyle(.red)
                            Text(formattedAmount(item.expenses))
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        if item.income > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.down.circle.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.green)
                                Text(formattedAmount(item.income))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(.vertical, 4)

                if item.label != monthlyData.last?.label {
                    Divider()
                }
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
    }

    // MARK: - Empty State

    private func emptyChartView(message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.pie")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 200)
    }

    // MARK: - Computed Data

    private var categoryData: [CategoryChartItem] {
        let cal = Calendar.current
        let now = Date()
        let currentMonth = cal.component(.month, from: now)
        let currentYear  = cal.component(.year,  from: now)

        let thisMonth = transactions.filter { t in
            t.isExpense &&
            t.monthYear.month == currentMonth &&
            t.monthYear.year  == currentYear
        }

        let catMap = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
        var totals: [UUID: Double] = [:]
        for t in thisMonth {
            if let catId = t.categoryId {
                totals[catId, default: 0] += t.amount
            }
        }

        let grandTotal = totals.values.reduce(0, +)

        return totals
            .compactMap { (catId, total) -> CategoryChartItem? in
                guard let cat = catMap[catId] else { return nil }
                let pct = grandTotal > 0 ? Int((total / grandTotal) * 100) : 0
                return CategoryChartItem(
                    categoryId: catId,
                    categoryName: cat.name,
                    iconName: cat.iconName,
                    color: Color(hex: cat.colorHex),
                    total: total,
                    percentage: pct
                )
            }
            .sorted { $0.total > $1.total }
    }

    private var monthlyData: [MonthlyChartItem] {
        let cal = Calendar.current
        let now = Date()
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM"

        var items: [MonthlyChartItem] = []

        for offset in stride(from: -5, through: 0, by: 1) {
            guard let targetDate = cal.date(byAdding: .month, value: offset, to: now) else { continue }
            let m = cal.component(.month, from: targetDate)
            let y = cal.component(.year,  from: targetDate)
            let label = fmt.string(from: targetDate)

            let monthTransactions = transactions.filter { t in
                t.monthYear.month == m && t.monthYear.year == y
            }
            let expenses = monthTransactions.filter(\.isExpense).reduce(0) { $0 + $1.amount }
            let income   = monthTransactions.filter { !$0.isExpense }.reduce(0) { $0 + $1.amount }

            items.append(MonthlyChartItem(label: label, expenses: expenses, income: income))
        }
        return items
    }

    // MARK: - Helpers

    private var currentMonthTitle: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MMMM yyyy"
        return fmt.string(from: Date())
    }

    private func formattedAmount(_ value: Double) -> String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.locale = Locale.current
        return fmt.string(from: NSDecimalNumber(value: value)) ?? "\(value)"
    }

    private func compactAmount(_ value: Double) -> String {
        if value >= 1000 {
            let k = value / 1000
            return String(format: "$%.1fk", k)
        }
        return String(format: "$%.0f", value)
    }
}

// MARK: - Chart Data Types

private struct CategoryChartItem {
    let categoryId: UUID
    let categoryName: String
    let iconName: String
    let color: Color
    let total: Double
    let percentage: Int
}

private struct MonthlyChartItem {
    let label: String
    let expenses: Double
    let income: Double
}

// MARK: - ChartTab

enum ChartTab: String, CaseIterable, Identifiable {
    case byCategory   = "By Category"
    case monthlyTrend = "Monthly Trend"

    var id: String { rawValue }
}
