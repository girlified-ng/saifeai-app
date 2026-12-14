import NetworkExtension
import Foundation

class DNSBlockingService {
    static let shared = DNSBlockingService()

    func isDNSEnabled(completion: @escaping (Bool) -> Void) {
        let manager = NEDNSSettingsManager.shared()
        manager.loadFromPreferences { error in
            if error != nil {
                completion(false)
                return
            }
            completion(manager.isEnabled)
        }
    }

    func enableDNS(completion: ((Bool) -> Void)? = nil) {
        let manager = NEDNSSettingsManager.shared()
        manager.loadFromPreferences { error in
            if let error = error {
                print("Failed to load DNS preferences: \(error)")
                completion?(false)
                return
            }

            let dohSettings = NEDNSOverHTTPSSettings(servers: ["doh.safesurfer.io"])
            dohSettings.serverURL = URL(string: "https://doh.safesurfer.io/dns-query")

            manager.dnsSettings = dohSettings
            manager.localizedDescription = "SaifeAI Secure DNS"

            manager.saveToPreferences { saveError in
                if let saveError = saveError {
                    print("Failed to save DNS settings: \(saveError)")
                    completion?(false)
                } else {
                    print("DNS settings saved — user may need to approve in Settings")
                    completion?(true)
                }
            }
        }
    }

    func disableDNS(completion: ((Bool) -> Void)? = nil) {
        let manager = NEDNSSettingsManager.shared()
        manager.removeFromPreferences { error in
            if let error = error {
                print("Failed to remove DNS settings: \(error)")
                completion?(false)
            } else {
                print("DNS settings removed")
                completion?(true)
            }
        }
    }
}
