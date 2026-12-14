import Flutter
import UIKit
import FamilyControls

@main
@objc class AppDelegate: FlutterAppDelegate {
    private var protectionEventSink: FlutterEventSink?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        let controller: FlutterViewController = window?.rootViewController as! FlutterViewController
        let messenger = controller.binaryMessenger

        setupPlatformBridge(controller: controller, messenger: messenger)
        setupNativeChannel(messenger: messenger)
        setupProtectionEventChannel(messenger: messenger)

        GeneratedPluginRegistrant.register(with: self)
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    override func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        if url.scheme == "saifeai" {
            notifyOpenProtectionDashboard()
            return true
        }
        return super.application(app, open: url, options: options)
    }

    private func setupPlatformBridge(controller: FlutterViewController, messenger: FlutterBinaryMessenger) {
        let bridgeChannel = FlutterMethodChannel(
            name: "com.saifeai.guardian/platform_bridge",
            binaryMessenger: messenger
        )

        bridgeChannel.setMethodCallHandler { [weak self] call, result in
            switch call.method {
            case "checkPermissionStatuses":
                self?.handleCheckPermissionStatuses(result: result)
            case "requestNativePermissions":
                self?.handleRequestNativePermissions(call: call, result: result)
            case "startDigitalSafeguard":
                self?.handleStartDigitalSafeguard(call: call, result: result)
            case "syncProtectedApps":
                self?.handleSyncProtectedApps(call: call, result: result)
            case "stopDigitalSafeguard":
                self?.handleStopDigitalSafeguard(result: result)
            case "returnToSaifeApp":
                self?.handleReturnToSaifeApp(result: result)
            case "presentAppPicker":
                self?.handlePresentAppPicker(from: controller, result: result)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    private func setupNativeChannel(messenger: FlutterBinaryMessenger) {
        let nativeChannel = FlutterMethodChannel(
            name: "com.girlified.saife/native",
            binaryMessenger: messenger
        )

        nativeChannel.setMethodCallHandler { call, result in
            switch call.method {
            case "setProtectionActive":
                let active = (call.arguments as? [String: Any])?["active"] as? Bool ?? false
                ProtectionPrefs.shared.monitoringEnabled = active
                if active {
                    AppShieldController.shared.enableShield()
                } else {
                    AppShieldController.shared.disableShield()
                }
                result(nil)
            case "getStatistics":
                result([
                    "blockedCount": ProtectionPrefs.shared.blockedCount,
                    "scanCount": ProtectionPrefs.shared.scanCount,
                ])
            case "isAccessibilityServiceEnabled":
                result(false)
            case "canDrawOverlays":
                result(true)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    private func setupProtectionEventChannel(messenger: FlutterBinaryMessenger) {
        let eventChannel = FlutterEventChannel(
            name: "com.girlified.saife/events",
            binaryMessenger: messenger
        )
        eventChannel.setStreamHandler(self)
    }

    private func handleCheckPermissionStatuses(result: @escaping FlutterResult) {
        let familyControlsGranted = AppShieldController.shared.isAuthorized()

        DNSBlockingService.shared.isDNSEnabled { dnsEnabled in
            result([
                "vpn": dnsEnabled,
                "dns": dnsEnabled,
                "accessibility": false,
                "familyControls": familyControlsGranted,
            ])
        }
    }

    private func handleRequestNativePermissions(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let type = args["type"] as? String else {
            result(false)
            return
        }

        if type == "familyControls" {
            AppShieldController.shared.requestAuthorization { success in
                result(success)
            }
        } else {
            result(false)
        }
    }

    private func handleStartDigitalSafeguard(call: FlutterMethodCall, result: @escaping FlutterResult) {
        if let args = call.arguments as? [String: Any],
           let keywords = args["keywords"] as? [String] {
            let normalized = keywords
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                .filter { !$0.isEmpty }
            ProtectionPrefs.shared.keywords = Set(normalized)
        }

        ProtectionPrefs.shared.monitoringEnabled = true

        DNSBlockingService.shared.enableDNS { _ in
            AppShieldController.shared.enableShield()
            result(true)
        }
    }

    private func handleSyncProtectedApps(call: FlutterMethodCall, result: @escaping FlutterResult) {
        if let args = call.arguments as? [String: Any],
           let packages = args["packages"] as? [String] {
            let normalized = packages
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            ProtectionPrefs.shared.enabledBundleIds = Set(normalized)
        }

        AppShieldController.shared.enableShield()
        result(true)
    }

    private func handleStopDigitalSafeguard(result: @escaping FlutterResult) {
        ProtectionPrefs.shared.monitoringEnabled = false
        DNSBlockingService.shared.disableDNS { _ in
            AppShieldController.shared.disableShield()
            result(true)
        }
    }

    private func handleReturnToSaifeApp(result: @escaping FlutterResult) {
        if let url = URL(string: "saifeai://protection") {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        notifyOpenProtectionDashboard()
        result(true)
    }

    private func handlePresentAppPicker(from controller: FlutterViewController, result: @escaping FlutterResult) {
        guard #available(iOS 15.0, *) else {
            result(false)
            return
        }

        guard AppShieldController.shared.isAuthorized() else {
            result(false)
            return
        }

        DispatchQueue.main.async {
            FamilyActivityPickerPresenter.shared.present(from: controller) { success in
                result(success)
            }
        }
    }

    private func notifyOpenProtectionDashboard() {
        protectionEventSink?([
            "event": "open_protection_dashboard",
            "timestamp": Int(Date().timeIntervalSince1970 * 1000),
        ])
    }
}

extension AppDelegate: FlutterStreamHandler {
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        protectionEventSink = events
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        protectionEventSink = nil
        return nil
    }
}
