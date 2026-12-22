import ManagedSettings
import ManagedSettingsUI
import UIKit

final class PrayerShield: ShieldConfigurationDataSource {
    private var buttonText: String {
        #if PRAYER_DIRECT_OPEN || compiler(>=6.4)
        if #available(iOS 26.5, *) { return "Open Prayer Focus" }
        #endif
        return "Close app"
    }

    private func appearance() -> ShieldConfiguration {
        let accent = UIColor(red: 0.81, green: 0.73, blue: 1, alpha: 1)
        let night = UIColor(red: 0.07, green: 0.08, blue: 0.19, alpha: 1)
        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialDark,
            backgroundColor: night,
            icon: UIImage(systemName: "moon.stars.fill")?.withTintColor(accent, renderingMode: .alwaysOriginal),
            title: .init(text: "Pause and pray.", color: .white),
            subtitle: .init(text: "Open Prayer Focus to pray and unlock your apps for today.", color: accent),
            primaryButtonLabel: .init(text: buttonText, color: night),
            primaryButtonBackgroundColor: accent
        )
    }
    override func configuration(shielding application: Application) -> ShieldConfiguration { appearance() }
    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration { appearance() }
    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration { appearance() }
    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration { appearance() }
}
