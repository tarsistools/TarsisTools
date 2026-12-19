import AppKit
import SwiftUI
import AireCore

@MainActor
final class SettingsWindowController: NSWindowController {
    init(model: AppModel, prefs: Preferences, initialSection: SettingsSection = .general) {
        let root = SettingsView(initialSection: initialSection)
            .environmentObject(model)
            .environmentObject(prefs)
        let hosting = NSHostingController(rootView: root)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 820, height: 640),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = L("Aire Settings")
        window.contentViewController = hosting
        window.setContentSize(NSSize(width: 820, height: 640))
        window.minSize = NSSize(width: 790, height: 600)
        window.isReleasedWhenClosed = false
        window.center()
        window.setFrameAutosaveName("Aire.SettingsWindow")

        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("SettingsWindowController se crea siempre por código.")
    }

    func present() {
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func refreshLocalizedTitle() {
        window?.title = L("Aire Settings")
    }
}

@MainActor
final class DashboardWindowController: NSObject, NSWindowDelegate {
    let window: NSWindow
    var onClose: (() -> Void)?

    init(model: AppModel, prefs: Preferences) {
        let root = DashboardView()
            .environmentObject(model)
            .environmentObject(prefs)
        let hosting = NSHostingController(rootView: root)

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1000, height: 700),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = L("Aire — Control Tower")
        window.contentViewController = hosting
        window.setContentSize(NSSize(width: 1000, height: 700))
        window.minSize = NSSize(width: 930, height: 640)
        window.isReleasedWhenClosed = false
        window.center()
        window.setFrameAutosaveName("Aire.DashboardWindow")

        super.init()
        window.delegate = self
    }

    func present() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func refreshLocalizedTitle() {
        window.title = L("Aire — Control Tower")
    }

    nonisolated func windowWillClose(_ notification: Notification) {
        Task { @MainActor [weak self] in
            self?.onClose?()
        }
    }
}

/// Ventana del boleto de la Edición Piloto. Se recrea con el motivo adecuado cada vez que se abre.
@MainActor
final class PaywallWindowController: NSObject, NSWindowDelegate {
    let window: NSWindow
    private var onClose: (() -> Void)?

    init(
        model: AppModel,
        prefs: Preferences,
        reason: PaywallReason,
        onBuy: @escaping () -> Void,
        onEnterKey: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        let root = PaywallView(reason: reason, onBuy: onBuy, onEnterKey: onEnterKey, onClose: onClose)
            .environmentObject(model)
            .environmentObject(prefs)
        let hosting = NSHostingController(rootView: root)

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 700),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = L("Aire — Pilot Edition")
        window.contentViewController = hosting
        window.setContentSize(NSSize(width: 620, height: 700))
        window.isReleasedWhenClosed = false
        window.center()

        super.init()
        window.delegate = self
        self.onClose = onClose
    }

    func present() {
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func refreshLocalizedTitle() {
        window.title = L("Aire — Pilot Edition")
    }

    func closeWindow() {
        window.close()
    }

    nonisolated func windowWillClose(_ notification: Notification) {
        Task { @MainActor [weak self] in
            self?.onClose?()
        }
    }
}
