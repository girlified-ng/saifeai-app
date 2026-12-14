import Foundation
import FamilyControls

@available(iOS 15.0, *)
final class FamilyActivitySelectionStore {
    static let shared = FamilyActivitySelectionStore()

    private let selectionKey = "family_activity_selection"
    private var defaults: UserDefaults {
        UserDefaults(suiteName: "group.com.girlified.saifeai") ?? .standard
    }

    func save(_ selection: FamilyActivitySelection) {
        guard let data = try? JSONEncoder().encode(selection) else { return }
        defaults.set(data, forKey: selectionKey)
    }

    func load() -> FamilyActivitySelection {
        guard let data = defaults.data(forKey: selectionKey),
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else {
            return FamilyActivitySelection()
        }
        return selection
    }

    var hasSelectedApps: Bool {
        !load().applicationTokens.isEmpty
    }
}
