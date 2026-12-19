import Foundation
import AppKit
import UserNotifications
import AireCore

/// Notificaciones locales para apps inactivas, con acciones «Cerrar app» e «Ignorar».
/// La autenticación se pide de forma perezosa: solo cuando hace falta y el usuario
/// mantiene activados los avisos.
@MainActor
final class NotificationService: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationService()

    static let categoryIdentifier = "AIRE_INACTIVE"
    static let quitAction = "AIRE_QUIT"
    static let ignoreAction = "AIRE_IGNORE"

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    var onQuit: ((String) -> Void)?
    var onIgnore: ((String) -> Void)?
    var onOpen: (() -> Void)?

    private var didConfigure = false

    private var isAvailable: Bool {
        Bundle.main.bundleURL.pathExtension == "app" && Bundle.main.bundleIdentifier != nil
    }

    /// `UNUserNotificationCenter.current()` lanza una excepción si el proceso no
    /// pertenece a un bundle .app válido, así que solo se obtiene cuando existe.
    private var center: UNUserNotificationCenter? {
        guard isAvailable else { return nil }
        return UNUserNotificationCenter.current()
    }

    private override init() {
        super.init()
    }

    /// Debe llamarse al arrancar la app, antes de terminar el lanzamiento.
    func configure() {
        guard let center, !didConfigure else { return }
        didConfigure = true
        center.delegate = self
        registerCategories(center: center)
        refreshStatus()
    }

    /// Vuelve a registrar las acciones con los títulos del idioma activo.
    func refreshCategories() {
        guard didConfigure, let center else { return }
        registerCategories(center: center)
    }

    private func registerCategories(center: UNUserNotificationCenter) {
        let quit = UNNotificationAction(identifier: Self.quitAction, title: L("Close app"), options: [])
        let ignore = UNNotificationAction(identifier: Self.ignoreAction, title: L("Ignore"), options: [])
        let category = UNNotificationCategory(
            identifier: Self.categoryIdentifier,
            actions: [quit, ignore],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([category])
    }

    func refreshStatus() {
        guard let center else {
            authorizationStatus = .denied
            return
        }
        center.getNotificationSettings { [weak self] settings in
            Task { @MainActor in
                self?.authorizationStatus = settings.authorizationStatus
            }
        }
    }

    /// Consulta el permiso actual sin mostrar ningún diálogo.
    @discardableResult
    func currentAuthorizationStatus() async -> UNAuthorizationStatus {
        guard let center else {
            authorizationStatus = .denied
            return .denied
        }
        let status = await fetchStatus(from: center)
        authorizationStatus = status
        return status
    }

    /// Pide permiso si aún no se ha decidido. Devuelve el estado final.
    @discardableResult
    func requestAuthorization() async -> UNAuthorizationStatus {
        guard let center else {
            authorizationStatus = .denied
            return .denied
        }
        var status = await fetchStatus(from: center)
        if status == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .badge])
            status = await fetchStatus(from: center)
        }
        authorizationStatus = status
        return status
    }

    private func fetchStatus(from center: UNUserNotificationCenter) async -> UNAuthorizationStatus {
        await withCheckedContinuation { (continuation: CheckedContinuation<UNAuthorizationStatus, Never>) in
            center.getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }

    /// Envía una notificación de app inactiva. Si el permiso está denegado, no hace nada:
    /// el aviso dentro de Aire sigue funcionando.
    func notifyInactive(key: String, appName: String, footprint: UInt64, idleSeconds: TimeInterval) async {
        guard let center else { return }
        let current = await fetchStatus(from: center)
        if current == .notDetermined {
            _ = await requestAuthorization()
        } else {
            authorizationStatus = current
        }
        guard authorizationStatus == .authorized || authorizationStatus == .provisional else { return }

        let content = UNMutableNotificationContent()
        content.title = L("%@ is still open and unused", appName)
        let idleText = MemoryFormat.duration(seconds: idleSeconds)
        content.body = L("It has been idle for %@ and uses %@. Close it to recover memory.", idleText, MemoryFormat.bytes(footprint))
        content.categoryIdentifier = Self.categoryIdentifier
        content.userInfo = ["key": key]
        content.sound = nil

        let request = UNNotificationRequest(
            identifier: "aire.inactiva.\(key)",
            content: content,
            trigger: nil
        )
        try? await center.add(request)
    }

    func openSystemNotificationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let key = response.notification.request.content.userInfo["key"] as? String
        let action = response.actionIdentifier
        await MainActor.run {
            switch action {
            case Self.quitAction:
                if let key { self.onQuit?(key) }
            case Self.ignoreAction:
                if let key { self.onIgnore?(key) }
            default:
                self.onOpen?()
            }
        }
    }
}
