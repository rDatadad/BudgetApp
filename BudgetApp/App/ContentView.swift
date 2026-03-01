import SwiftUI

struct ContentView: View {
    @State private var selectedTab: AppTab = .dashboard

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }
                .tag(AppTab.dashboard)

            TransactionsView()
                .tabItem {
                    Label("Transactions", systemImage: "list.bullet.rectangle.fill")
                }
                .tag(AppTab.transactions)

            ChartsView()
                .tabItem {
                    Label("Charts", systemImage: "chart.pie.fill")
                }
                .tag(AppTab.charts)

            CategoriesView()
                .tabItem {
                    Label("Categories", systemImage: "tag.fill")
                }
                .tag(AppTab.categories)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(AppTab.settings)
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - AppTab

enum AppTab: Hashable {
    case dashboard
    case transactions
    case charts
    case categories
    case settings
}
