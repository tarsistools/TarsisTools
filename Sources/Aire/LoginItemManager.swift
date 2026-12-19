import Foundation
import AppKit
import ServiceManagement
import AireCore

/// Gestiona el inicio automático con `SMAppService.mainApp` (macOS 13+).
@MainActor
final class LoginItemManager: ObservableObject {
    @Published private(set) var isEnabled = false
    @Published private(set) var requiresApproval = false
    @Published var errorMessage: String?

    private let service = SMAppService.mainApp

    /// Texto localizado del estado actual; se calcula al pintar para reflejar cambios de idioma.
    var statusDetail: String {
        switch service.status {
        case .enabled:
            return L("Aire opens automatically at login.")
        case .requiresApproval:
            return L("macOS requires you to approve Aire in System Settings › General › Login Items.")
        case .notRegistered:
            return L("Aire does not open automatically at login.")
        case .notFound:
            return L("Move Aire to the Applications folder to enable this option.")
        @unknown default:
            return L("Unknown login item status.")
        }
    }

    init() {
        refresh()
    }

    func refresh() {
        switch service.status {
        case .enabled:
            isEnabled = true
            requiresApproval = false
        case .requiresApproval:
            isEnabled = false
            requiresApproval = true
        case .notRegistered:
            isEnabled = false
            requiresApproval = false
        case .notFound:
            isEnabled = false
            requiresApproval = false
        @unknown default:
            isEnabled = false
            requiresApproval = false
        }
    }

    func setEnabled(_ enabled: Bool) {
        errorMessage = nil
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            errorMessage = friendlyMessage(for: error, enabling: enabled)
        }
        refresh()
    }

    func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    private func friendlyMessage(for error: Error, enabling: Bool) -> String {
        let nsError = error as NSError
        if nsError.code == 1 {
            return L("Could not change launch at login. Install Aire in /Applications and try again.")
        }
        if enabling {
            return L("Could not enable launch at login: %@", error.localizedDescription)
        }
        return L("Could not disable launch at login: %@", error.localizedDescription)
    }
}
