import SwiftUI
import UIKit

// MARK: - AdBannerView
//
// A UIViewRepresentable ad banner placeholder that is structured for easy
// real-SDK integration. The `adProvider` closure receives the UIView container
// and is responsible for configuring and adding the real ad view as a subview.
//
// TODO: To integrate Google AdMob GADBannerView:
//   1. Add Google Mobile Ads SDK via Swift Package Manager or CocoaPods
//   2. Import GoogleMobileAds
//   3. Replace `DefaultAdProvider` with a `GADBannerView`-based provider:
//      ```
//      let bannerView = GADBannerView(adSize: GADAdSizeBanner)
//      bannerView.adUnitID = "ca-app-pub-XXXXXX/YYYYYY"
//      bannerView.rootViewController = /* your root view controller */
//      bannerView.load(GADRequest())
//      container.addSubview(bannerView)
//      ```
//   4. Set `AdBannerView(adProvider: YourGADProvider())`
//   Full docs: https://developers.google.com/admob/ios/banner

// MARK: - AdProvider Protocol

protocol AdProvider {
    /// Called when the banner UIView is created or updated.
    /// Implementations should configure and insert the real ad view as a subview of `container`.
    func configureAdView(in container: UIView)
}

// MARK: - Default (Placeholder) Provider

struct DefaultAdProvider: AdProvider {
    func configureAdView(in container: UIView) {
        // Remove previous subviews to avoid duplication on update
        container.subviews.forEach { $0.removeFromSuperview() }

        // Placeholder banner styling
        container.backgroundColor = UIColor(red: 1.0, green: 0.8, blue: 0.0, alpha: 1.0)

        let label = UILabel()
        label.text = "Advertisement"
        label.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        label.textColor = UIColor(white: 0.3, alpha: 1)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false

        let iconView = UIImageView(image: UIImage(systemName: "rectangle.and.hand.point.up.left.fill"))
        iconView.tintColor = UIColor(white: 0.4, alpha: 1)
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false

        let stackView = UIStackView(arrangedSubviews: [iconView, label])
        stackView.axis = .horizontal
        stackView.spacing = 6
        stackView.alignment = .center
        stackView.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(stackView)
        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 16),
            iconView.heightAnchor.constraint(equalToConstant: 16),
            stackView.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            stackView.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
    }
}

// MARK: - AdBannerUIView (UIViewRepresentable)

struct AdBannerView: UIViewRepresentable {
    var adProvider: AdProvider = DefaultAdProvider()

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        adProvider.configureAdView(in: container)
        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        adProvider.configureAdView(in: uiView)
    }
}

// MARK: - SwiftUI Wrapper with fixed height

extension AdBannerView {
    static let bannerHeight: CGFloat = 50

    /// Returns a banner view pinned to the standard 50pt height
    static func standard(provider: AdProvider = DefaultAdProvider()) -> some View {
        AdBannerView(adProvider: provider)
            .frame(height: bannerHeight)
            .accessibilityLabel("Advertisement banner")
            .accessibilityHidden(true) // Ads don't need to be read by VoiceOver
    }
}
