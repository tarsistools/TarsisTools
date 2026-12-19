import AppKit
import SwiftUI
import Carbon
import AireCore

@main
struct AireApplication {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let prefs = Preferences()
    private var model: AppModel!
    private var statusController: StatusBarController!
    private var settingsController: SettingsWindowController?
    private var dashboardController: DashboardWindowController?
    private var paywallController: PaywallWindowController?

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        NSApp.appearance = prefs.appearance.nsAppearance
        NotificationService.shared.configure()
        setupMainMenu()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        _ = UpdaterController.shared
        model = AppModel(preferences: prefs)
        statusController = StatusBarController(model: model, prefs: prefs)

        model.onOpenSettings = { [weak self] in
            guard let self else { return }
            self.statusController.closePopover()
            self.showSettings()
        }
        model.onOpenDashboard = { [weak self] in
            guard let self else { return }
            self.statusController.closePopover()
            self.showDashboard()
        }
        model.onRequestPaywall = { [weak self] reason in
            guard let self else { return }
            self.statusController.closePopover()
            self.showPaywall(reason)
        }
        model.onLanguageChange = { [weak self] in
            self?.languageDidChange()
        }

        HotKeyManager.shared.configure { [weak self] in
            Task { @MainActor [weak self] in
                self?.statusController.togglePopover()
            }
        }
        HotKeyManager.shared.setEnabled(prefs.hotkeyEnabled)

        model.start()
    }

    private func languageDidChange() {
        setupMainMenu()
        settingsController?.refreshLocalizedTitle()
        dashboardController?.refreshLocalizedTitle()
        paywallController?.refreshLocalizedTitle()
        NotificationService.shared.refreshCategories()
        statusController?.updateStatusItem()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            statusController.showPopover()
        }
        return true
    }

    // MARK: - Ventanas

    private func showSettings(section: SettingsSection = .general, forceRecreate: Bool = false) {
        if settingsController == nil || forceRecreate {
            settingsController?.close()
            settingsController = SettingsWindowController(model: model, prefs: prefs, initialSection: section)
        }
        settingsController?.present()
        aireDebugLog("showSettings frame=\(settingsController?.window?.frame ?? .zero)")
    }

    private func showPaywall(_ reason: PaywallReason) {
        paywallController?.closeWindow()
        let controller = PaywallWindowController(
            model: model,
            prefs: prefs,
            reason: reason,
            onBuy: { [weak self] in self?.openPurchasePage() },
            onEnterKey: { [weak self] in self?.openLicenseSettingsFromPaywall() },
            onClose: { [weak self] in self?.paywallController?.closeWindow() }
        )
        paywallController = controller
        controller.present()
    }

    private func openPurchasePage() {
        if let url = URL(string: AppConfig.purchaseURL) {
            NSWorkspace.shared.open(url)
        }
    }

    private func openLicenseSettingsFromPaywall() {
        paywallController?.closeWindow()
        paywallController = nil
        statusController.closePopover()
        showSettings(section: .license, forceRecreate: true)
    }

    @objc private func menuOpenLicense() {
        statusController.closePopover()
        showSettings(section: .license, forceRecreate: true)
    }

    @objc private func menuCheckForUpdates() {
        UpdaterController.shared.checkForUpdates()
    }

    private func showDashboard() {
        if dashboardController == nil {
            let controller = DashboardWindowController(model: model, prefs: prefs)
            controller.onClose = { [weak self] in
                self?.model.setDashboardOpen(false)
            }
            dashboardController = controller
        }
        model.setDashboardOpen(true)
        dashboardController?.present()
        aireDebugLog("showDashboard frame=\(dashboardController?.window.frame ?? .zero)")
    }

    // MARK: - Menú principal mínimo (edición de texto y atajos estándar)

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: L("About Aire"),
            action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
            keyEquivalent: ""
        )
        let licenseItem = NSMenuItem(
            title: L("Pilot Edition License…"),
            action: #selector(menuOpenLicense),
            keyEquivalent: ""
        )
        licenseItem.target = self
        appMenu.addItem(licenseItem)
        let updatesItem = NSMenuItem(
            title: L("Check for Updates…"),
            action: #selector(menuCheckForUpdates),
            keyEquivalent: ""
        )
        updatesItem.target = self
        appMenu.addItem(updatesItem)
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: L("Hide Aire"),
            action: #selector(NSApplication.hide(_:)),
            keyEquivalent: "h"
        )
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: L("Quit Aire"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appItem.submenu = appMenu

        let editItem = NSMenuItem()
        mainMenu.addItem(editItem)
        let editMenu = NSMenu(title: L("Edit"))
        editMenu.addItem(withTitle: L("Undo"), action: Selector(("undo:")), keyEquivalent: "z")
        let redo = editMenu.addItem(withTitle: L("Redo"), action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: L("Cut"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: L("Copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: L("Paste"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: L("Select All"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu

        let windowItem = NSMenuItem()
        mainMenu.addItem(windowItem)
        let windowMenu = NSMenu(title: L("Window"))
        windowMenu.addItem(
            withTitle: L("Close"),
            action: #selector(NSWindow.performClose(_:)),
            keyEquivalent: "w"
        )
        windowMenu.addItem(
            withTitle: L("Minimize"),
            action: #selector(NSWindow.performMiniaturize(_:)),
            keyEquivalent: "m"
        )
        windowItem.submenu = windowMenu
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = mainMenu
    }
}
