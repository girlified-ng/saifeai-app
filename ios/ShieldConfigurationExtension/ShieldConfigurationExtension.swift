import ManagedSettings
import ManagedSettingsUI
import UIKit

@available(iOS 15.0, *)
class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeShieldConfiguration()
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        makeShieldConfiguration()
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeShieldConfiguration()
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        makeShieldConfiguration()
    }

    private func makeShieldConfiguration() -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterial,
            backgroundColor: UIColor(red: 0.10, green: 0.10, blue: 0.18, alpha: 1.0),
            icon: UIImage(systemName: "exclamationmark.shield.fill"),
            title: ShieldConfiguration.Label(text: "Harmful Content Detected", color: .white),
            subtitle: ShieldConfiguration.Label(
                text: "SaifeAI has restricted this app to help keep you safe online.",
                color: UIColor(white: 0.85, alpha: 1.0)
            ),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Open SaifeAI", color: .white),
            primaryButtonBackgroundColor: UIColor(red: 0.55, green: 0.36, blue: 0.96, alpha: 1.0),
            secondaryButtonLabel: ShieldConfiguration.Label(text: "OK", color: UIColor(white: 0.9, alpha: 1.0))
        )
    }
}
