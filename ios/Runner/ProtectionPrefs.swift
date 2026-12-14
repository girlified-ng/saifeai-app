import Foundation

/// Mirrors Android `GirlifiedPrefs` for keywords, monitoring state, and bundle IDs.
final class ProtectionPrefs {
    static let shared = ProtectionPrefs()

    private let suiteName = "group.com.girlified.saifeai"
    private var defaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    private enum Keys {
        static let keywords = "protection_keywords"
        static let enabledBundleIds = "protection_enabled_bundle_ids"
        static let monitoringEnabled = "accessibility_monitoring_enabled"
        static let blockedCount = "blocked_count"
        static let scanCount = "scan_count"
    }

    var keywords: Set<String> {
        get {
            let stored = defaults.stringArray(forKey: Keys.keywords) ?? []
            return Set(stored.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }.filter { !$0.isEmpty })
        }
        set {
            defaults.set(Array(newValue), forKey: Keys.keywords)
        }
    }

    var enabledBundleIds: Set<String> {
        get { Set(defaults.stringArray(forKey: Keys.enabledBundleIds) ?? []) }
        set { defaults.set(Array(newValue), forKey: Keys.enabledBundleIds) }
    }

    var monitoringEnabled: Bool {
        get {
            if defaults.object(forKey: Keys.monitoringEnabled) == nil {
                return true
            }
            return defaults.bool(forKey: Keys.monitoringEnabled)
        }
        set { defaults.set(newValue, forKey: Keys.monitoringEnabled) }
    }

    var blockedCount: Int {
        get { defaults.integer(forKey: Keys.blockedCount) }
        set { defaults.set(newValue, forKey: Keys.blockedCount) }
    }

    var scanCount: Int {
        get { defaults.integer(forKey: Keys.scanCount) }
        set { defaults.set(newValue, forKey: Keys.scanCount) }
    }
}
