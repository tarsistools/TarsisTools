import Foundation
import AppKit
import ServiceManagement

/// Gestiona el inicio automático con `SMAppService.mainApp` (macOS 13+).
@MainActor
final class LoginItemManager: ObservableObject {
    @Published private(set) var isEnabled = false
    @Published private(set) var requiresApproval = false
    @Published private(set) var statusDetail = "Aire de TarsisTools se abre al iniciar sesión."
    @Published var errorMessage: String?

    private let service = SMAppService.mainApp

    init() {
        refresh()
    }

    func refresh() {
        switch service.status {
        case .enabled:
            isEnabled = true
            requiresApproval = false
            statusDetail = "Aire de TarsisTools se abre automáticamente al iniciar sesión."
        case .requiresApproval:
            isEnabled = false
            requiresApproval = true
            statusDetail = "macOS requiere que apruebes Aire de TarsisTools en Ajustes del Sistema › General › Inicio."
        case .notRegistered:
            isEnabled = false
            requiresApproval = false
            statusDetail = "Aire de TarsisTools no se abre automáticamente al iniciar sesión."
        case .notFound:
            isEnabled = false
            requiresApproval = false
            statusDetail = "Mueve Aire de TarsisTools a la carpeta Aplicaciones para activar esta opción."
        @unknown default:
            isEnabled = false
            requiresApproval = false
            statusDetail = "Estado de inicio desconocido."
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
            return "No se pudo cambiar el inicio automático. Instala Aire de TarsisTools en /Aplicaciones y vuelve a intentarlo."
        }
        return "No se pudo \(enabling ? "activar" : "desactivar") el inicio automático: \(error.localizedDescription)"
    }
}
