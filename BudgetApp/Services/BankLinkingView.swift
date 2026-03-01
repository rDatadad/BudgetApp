import SwiftUI

// MARK: - BankLinkingView

struct BankLinkingView: View {
    @State private var plaidService = PlaidService()
    @State private var showingLinkSheet = false
    @State private var showingRemoveConfirmation = false
    @State private var accountToRemove: MockLinkedAccount? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                AdBannerView.standard()

                if plaidService.linkedAccounts.isEmpty {
                    emptyStateView
                } else {
                    accountsListView
                }
            }
            .navigationTitle("Linked Accounts")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        plaidService.openLink()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Link a bank account")
                }
            }
            .sheet(isPresented: $plaidService.isLinkPresented) {
                PlaidLinkPlaceholderView(plaidService: plaidService)
            }
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "building.columns.fill")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)
                .padding(.bottom, 8)

            VStack(spacing: 8) {
                Text("No Linked Accounts")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("Connect your bank to automatically import transactions and stay on top of your spending.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button {
                plaidService.openLink()
            } label: {
                Label("Connect Bank Account", systemImage: "link")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 32)
            .accessibilityHint("Opens the bank connection flow")

            Text("Bank-level 256-bit encryption. We never store your credentials.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()
        }
    }

    // MARK: - Accounts List

    private var accountsListView: some View {
        List {
            Section("Connected Accounts") {
                ForEach(plaidService.linkedAccounts) { account in
                    AccountRow(account: account) {
                        accountToRemove = account
                        showingRemoveConfirmation = true
                    }
                }
            }

            Section {
                Button {
                    plaidService.openLink()
                } label: {
                    Label("Add Another Account", systemImage: "plus.circle.fill")
                }
            }
        }
        .confirmationDialog(
            "Remove Account",
            isPresented: $showingRemoveConfirmation,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                if let account = accountToRemove {
                    plaidService.removeAccount(id: account.id)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will disconnect the account and stop importing transactions.")
        }
    }
}

// MARK: - AccountRow

private struct AccountRow: View {
    let account: MockLinkedAccount
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.blue.opacity(0.15))
                    .frame(width: 44, height: 44)

                Image(systemName: "building.columns.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.blue)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(account.institutionName)
                    .font(.headline)

                Text("\(account.accountName) \(account.maskDisplay)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(account.formattedBalance)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text("Available")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive, action: onRemove) {
                Label("Remove", systemImage: "trash")
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(account.institutionName) \(account.accountName) ending in \(account.accountMask), balance \(account.formattedBalance)")
    }
}

// MARK: - PlaidLinkPlaceholderView
//
// This sheet simulates the Plaid Link UI.
//
// TODO: Remove this entire view and replace the sheet presentation in BankLinkingView
// with the real Plaid Link iOS SDK. See PlaidService.swift for full integration steps.
// Real SDK docs: https://plaid.com/docs/link/ios/

struct PlaidLinkPlaceholderView: View {
    var plaidService: PlaidService
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Simulated Plaid header bar
                HStack {
                    Image(systemName: "building.columns.fill")
                        .foregroundStyle(.white)
                    Text("Plaid")
                        .font(.headline)
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color(hex: "#00C272"))

                ScrollView {
                    VStack(spacing: 24) {
                        // Placeholder notice
                        VStack(spacing: 12) {
                            Image(systemName: "hammer.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.orange)

                            Text("Plaid SDK Placeholder")
                                .font(.title3)
                                .fontWeight(.semibold)

                            Text("This is a placeholder for the Plaid Link iOS SDK.\n\nIn production, replace this view with the real Plaid Link flow.\n\nSee PlaidService.swift for integration instructions.")
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                        .padding(.top, 32)

                        Divider()
                            .padding(.horizontal)

                        // Simulated bank selection
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Popular Institutions")
                                .font(.headline)
                                .padding(.horizontal)

                            ForEach(["Chase", "Bank of America", "Wells Fargo", "Citibank"], id: \.self) { bank in
                                Button {
                                    // Simulate connection
                                    plaidService.simulateSuccessfulLink()
                                } label: {
                                    HStack {
                                        Image(systemName: "building.columns")
                                            .frame(width: 32)
                                        Text(bank)
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding()
                                    .background(Color(.systemBackground))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color(.separator), lineWidth: 0.5)
                                    )
                                }
                                .padding(.horizontal)
                                .accessibilityLabel("Connect \(bank)")
                                .accessibilityHint("Simulates connecting this bank account")
                            }
                        }

                        if plaidService.isLoading {
                            ProgressView("Connecting...")
                                .padding()
                        }
                    }
                    .padding(.bottom, 32)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
