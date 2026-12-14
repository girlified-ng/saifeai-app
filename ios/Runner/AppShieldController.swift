import Foundation
import FamilyControls
import ManagedSettings

class AppShieldController {
    static let shared = AppShieldController()
    let store = ManagedSettingsStore()

    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        if #available(iOS 16.0, *) {
            Task {
                do {
                    try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                    completion(true)
                } catch {
                    print("Failed to authorize Family Controls: \(error)")
                    completion(false)
                }
            }
        } else if #available(iOS 15.0, *) {
            AuthorizationCenter.shared.requestAuthorization { result in
                switch result {
                case .success:
                    completion(true)
                case .failure(let error):
                    print("Failed to authorize Family Controls: \(error)")
                    completion(false)
                }
            }
        } else {
            completion(false)
        }
    }

    func isAuthorized() -> Bool {
        if #available(iOS 15.0, *) {
            return AuthorizationCenter.shared.authorizationStatus == .approved
        }
        return false
    }

    func enableShield() {
        guard #available(iOS 15.0, *) else { return }

        let selection = FamilyActivitySelectionStore.shared.load()
        let tokens = selection.applicationTokens

        guard !tokens.isEmpty else {
            print("[AppShield] No application tokens selected — open FamilyActivityPicker first")
            return
        }

        store.shield.applications = tokens
        print("[AppShield] Shield enabled for \(tokens.count) apps")
    }

    func disableShield() {
        if #available(iOS 15.0, *) {
            store.shield.applications = nil
            print("[AppShield] Shield disabled")
        }
    }
}
