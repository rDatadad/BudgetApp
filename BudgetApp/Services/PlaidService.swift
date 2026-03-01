import Foundation
import SwiftUI

// MARK: - PlaidService
//
// This service acts as the integration point for the Plaid Link iOS SDK.
//
// TODO: Replace the placeholder implementation with the real Plaid SDK:
//   1. Add the Plaid SDK via Swift Package Manager:
//      https://github.com/plaid/plaid-link-ios
//   2. Import LinkKit in this file: `import LinkKit`
//   3. Replace `PlaidLinkToken` fetching with a call to your backend /api/create_link_token
//   4. Replace `openLink()` with:
//      ```
//      let config = LinkTokenConfiguration(token: linkToken) { success in
//          // Handle success: exchange public_token via your backend
//          // POST /api/exchange_public_token with success.publicToken
//      } onExit: { exit in
//          // Handle exit / errors
//      }
//      let result = Plaid.create(config)
//      result.open(presentUsing: .viewController(self))
//      ```
//   Full docs: https://plaid.com/docs/link/ios/

@Observable
final class PlaidService {

    // MARK: - State
    var isLinkPresented: Bool = false
    var isLoading: Bool = false
    var errorMessage: String? = nil
    var linkedAccounts: [MockLinkedAccount] = []

    // MARK: - Public Interface

    /// Initiates the Plaid Link flow.
    /// Currently shows a placeholder UI — swap with real Plaid SDK call (see TODO above).
    func openLink() {
        // TODO: Replace with real Plaid Link initiation (see file header comments)
        isLinkPresented = true
    }

    /// Simulates a successful bank connection (demo/testing only).
    /// Remove this when integrating the real SDK.
    func simulateSuccessfulLink() {
        isLoading = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self else { return }
            self.isLoading = false
            self.isLinkPresented = false

            let account = MockLinkedAccount(
                id: UUID(),
                institutionName: "Chase Bank",
                accountName: "Checking",
                accountMask: "4242",
                accountType: "checking",
                availableBalance: 4_820.50,
                currentBalance: 4_820.50
            )
            self.linkedAccounts.append(account)
        }
    }

    /// Removes a linked account (placeholder — real Plaid requires backend token management)
    func removeAccount(id: UUID) {
        linkedAccounts.removeAll { $0.id == id }
    }
}

// MARK: - Supporting Types

struct MockLinkedAccount: Identifiable {
    let id: UUID
    let institutionName: String
    let accountName: String
    let accountMask: String
    let accountType: String
    let availableBalance: Double
    let currentBalance: Double

    var formattedBalance: String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.locale = Locale.current
        return fmt.string(from: NSDecimalNumber(value: currentBalance)) ?? "\(currentBalance)"
    }

    var maskDisplay: String { "••••\(accountMask)" }
}
