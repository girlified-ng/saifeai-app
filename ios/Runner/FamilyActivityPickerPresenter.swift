import SwiftUI
import FamilyControls
import UIKit

@available(iOS 15.0, *)
final class FamilyActivityPickerPresenter: ObservableObject {
    static let shared = FamilyActivityPickerPresenter()

    @Published var selection = FamilyActivitySelectionStore.shared.load()
    private var completion: ((Bool) -> Void)?

    func present(from viewController: UIViewController, completion: @escaping (Bool) -> Void) {
        self.completion = completion
        selection = FamilyActivitySelectionStore.shared.load()

        let pickerView = AppPickerHostView(presenter: self)
        let hostingController = UIHostingController(rootView: pickerView)
        hostingController.modalPresentationStyle = .formSheet
        viewController.present(hostingController, animated: true)
    }

    fileprivate func finish(success: Bool) {
        if success {
            FamilyActivitySelectionStore.shared.save(selection)
            AppShieldController.shared.enableShield()
        }
        completion?(success)
        completion = nil
    }
}

@available(iOS 15.0, *)
private struct AppPickerHostView: View {
    @ObservedObject var presenter: FamilyActivityPickerPresenter
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            FamilyActivityPicker(selection: $presenter.selection)
                .navigationTitle("Select Apps to Protect")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            presenter.finish(success: false)
                            dismiss()
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            presenter.finish(success: true)
                            dismiss()
                        }
                    }
                }
        }
    }
}
