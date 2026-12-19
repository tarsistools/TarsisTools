import AppKit
import SwiftUI
import AireCore

/// Controla el ítem de la barra de menús, el popover y el menú contextual (clic derecho).
@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate {
    let statusItem: NSStatusItem
    let popover = NSPopover()

    private let model: AppModel
    private let prefs: Preferences
    private let hostingController: NSHostingController<AnyView>

    init(model: AppModel, prefs: Preferences) {
        self.model = model
        self.prefs = prefs
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        let root = AnyView(
            PopoverView()
                .environmentObject(model)
                .environmentObject(prefs)
        )
        let hosting = NSHostingController(rootView: root)
        hosting.sizingOptions = [.preferredContentSize]
        self.hostingController = hosting

        super.init()

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(handleStatusItemClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.imagePosition = .imageLeading
            button.setAccessibilityLabel("Aire de TarsisTools")
        }

        popover.contentViewController = hosting
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self

        model.onPresentationChange = { [weak self] in
            self?.updateStatusItem()
        }
        model.onRequestClosePopover = { [weak self] in
            self?.closePopover()
        }

        updateStatusItem()
    }

    // MARK: - Barra de menús

    func updateStatusItem() {
        guard let button = statusItem.button else { return }

        let presentation = MenuBarPresentation.make(
            snapshot: model.snapshot,
            display: prefs.menuBarDisplay,
            showIcon: prefs.showMenuBarIcon,
            warningAvailablePercent: prefs.autoRefreshThreshold,
            criticalAvailablePercent: prefs.criticalThreshold
        )

        let configuration = NSImage.SymbolConfiguration(pointSize: 13.5, weight: .semibold)
        let image = NSImage(systemSymbolName: "wind", accessibilityDescription: "Aire de TarsisTools")?
            .withSymbolConfiguration(configuration)
        image?.isTemplate = true
        button.image = presentation.showIcon ? image : nil
        button.imagePosition = .imageLeading

        let tint: NSColor?
        switch presentation.severity {
        case .normal:
            tint = nil
        case .warning:
            tint = .systemOrange
        case .critical:
            tint = .systemRed
        }
        button.contentTintColor = tint

        if presentation.title.isEmpty {
            button.attributedTitle = NSAttributedString(string: "")
        } else {
            let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
            let color: NSColor = tint ?? .labelColor
            let prefix = presentation.showIcon ? " " : ""
            button.attributedTitle = NSAttributedString(
                string: prefix + presentation.title,
                attributes: [.font: font, .foregroundColor: color]
            )
        }

        let snapshot = model.snapshot
        if snapshot.timestamp == .distantPast {
            button.toolTip = "Aire de TarsisTools · leyendo memoria…"
            button.setAccessibilityLabel("Aire de TarsisTools")
        } else {
            button.toolTip = "Aire de TarsisTools · \(MemoryFormat.percent(snapshot.usedFraction)) usado · \(MemoryFormat.bytes(snapshot.available)) disponibles · \(model.severity.title)"
            button.setAccessibilityLabel("Aire de TarsisTools, \(MemoryFormat.percent(snapshot.usedFraction)) de memoria usada, \(model.severity.title)")
        }
    }

    // MARK: - Popover

    @objc private func handleStatusItemClick(_ sender: NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    func togglePopover() {
        if popover.isShown {
            closePopover()
        } else {
            showPopover()
        }
    }

    func showPopover() {
        guard let button = statusItem.button else { return }
        model.setPopoverOpen(true)
        updateStatusItem()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
        button.highlight(true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            guard let self else { return }
            let view = self.popover.contentViewController?.view
            aireDebugLog("popover contentSize=\(self.popover.contentSize) preferred=\(self.popover.contentViewController?.preferredContentSize ?? .zero) viewFrame=\(view?.frame ?? .zero) windowFrame=\(view?.window?.frame ?? .zero) buttonWindow=\(button.window?.frame ?? .zero)")
        }
    }

    func closePopover() {
        if popover.isShown {
            popover.performClose(nil)
        }
        statusItem.button?.highlight(false)
    }

    nonisolated func popoverDidClose(_ notification: Notification) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.statusItem.button?.highlight(false)
            self.model.setPopoverOpen(false)
        }
    }

    // MARK: - Menú contextual

    private func showContextMenu() {
        guard let button = statusItem.button else { return }
        let menu = NSMenu()
        menu.autoenablesItems = false

        let info = NSMenuItem(
            title: "Aire de TarsisTools · \(MemoryFormat.percent(model.snapshot.usedFraction)) usado",
            action: nil,
            keyEquivalent: ""
        )
        info.isEnabled = false
        menu.addItem(info)

        let detail = NSMenuItem(
            title: "Disponible: \(MemoryFormat.bytes(model.snapshot.available)) de \(MemoryFormat.bytes(model.snapshot.total))",
            action: nil,
            keyEquivalent: ""
        )
        detail.isEnabled = false
        menu.addItem(detail)
        menu.addItem(.separator())

        let openPanel = NSMenuItem(title: "Abrir panel de memoria", action: #selector(menuOpenDashboard), keyEquivalent: "")
        openPanel.target = self
        menu.addItem(openPanel)

        let quick = NSMenuItem(
            title: model.isBusy ? "Liberando memoria…" : "Liberar memoria",
            action: #selector(menuQuickRefresh),
            keyEquivalent: ""
        )
        quick.target = self
        quick.isEnabled = !model.isBusy
        menu.addItem(quick)

        let deep = NSMenuItem(title: "Limpieza profunda…", action: #selector(menuDeepRefresh), keyEquivalent: "")
        deep.target = self
        deep.isEnabled = !model.isBusy
        menu.addItem(deep)

        menu.addItem(.separator())

        let settings = NSMenuItem(title: "Ajustes…", action: #selector(menuOpenSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "Salir de Aire de TarsisTools", action: #selector(menuQuit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
    }

    @objc private func menuOpenDashboard() {
        closePopover()
        model.openDashboard()
    }

    @objc private func menuQuickRefresh() {
        model.quickRefresh()
    }

    @objc private func menuDeepRefresh() {
        closePopover()
        model.deepRefresh()
    }

    @objc private func menuOpenSettings() {
        closePopover()
        model.openSettings()
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }
}
