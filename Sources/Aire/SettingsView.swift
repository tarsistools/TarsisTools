import SwiftUI
import AppKit
import UniformTypeIdentifiers
import UserNotifications
import AireCore

enum SettingsSection: String, CaseIterable, Identifiable {
    case general
    case menuBar
    case appearance
    case cleanup
    case alerts
    case license
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return L("General")
        case .menuBar: return L("Menu Bar")
        case .appearance: return L("Appearance")
        case .cleanup: return L("Cleanup")
        case .alerts: return L("Alerts")
        case .license: return L("License")
        case .about: return L("About")
        }
    }

    var icon: String {
        switch self {
        case .general: return "gearshape.fill"
        case .menuBar: return "menubar.rectangle"
        case .appearance: return "paintpalette.fill"
        case .cleanup: return "sparkles"
        case .alerts: return "bell.badge.fill"
        case .license: return "ticket.fill"
        case .about: return "info.circle.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .general: return L("Launch, performance and keyboard shortcut.")
        case .menuBar: return L("Choose what information is always at hand.")
        case .appearance: return L("Parchment and Night themes and cockpit pigments.")
        case .cleanup: return L("Control when and how memory is released.")
        case .alerts: return L("Idle app alerts and ignored list.")
        case .license: return L("Pilot Edition, purchase and activation of your Polar key.")
        case .about: return L("Information, privacy and shortcuts.")
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences
    @State private var section: SettingsSection

    init(initialSection: SettingsSection = .general) {
        _section = State(initialValue: initialSection)
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle()
                .fill(Theme.border)
                .frame(width: 1)
            content
        }
        .frame(minWidth: 790, minHeight: 600)
        .background(Theme.background)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                BrandMark(size: 30)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Aire")
                        .font(.aireDisplay(12.5, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(L("FLIGHT SETTINGS"))
                        .font(.aireLabel(7, weight: .bold))
                        .tracking(1.25)
                        .foregroundStyle(Theme.brass)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 18)
            .padding(.bottom, 14)

            OrnamentRule()
                .frame(width: 150)
                .padding(.horizontal, 16)
                .padding(.bottom, 10)

            VStack(spacing: 2) {
                ForEach(SettingsSection.allCases) { item in
                    SidebarTabButton(
                        section: item,
                        isSelected: section == item,
                        badge: badge(for: item)
                    ) {
                        section = item
                    }
                }
            }
            .padding(.horizontal, 9)

            Spacer(minLength: 12)

            VStack(alignment: .leading, spacing: 3) {
                Text("Aire")
                    .font(.aireLabel(10, weight: .bold))
                    .tracking(0.4)
                    .foregroundStyle(Theme.textSecondary)
                Text("\(AppInfo.versionLine) · macOS")
                    .font(.aireBody(9.8, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                Text("TarsisTools · 100 % local")
                    .font(.aireBody(9.8, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(14)
        }
        .frame(width: 198)
        .background(
            ZStack {
                Theme.surface
                LinearGradient(colors: [Theme.brass.opacity(0.08), Color.clear], startPoint: .top, endPoint: .center)
            }
        )
    }

    private func badge(for item: SettingsSection) -> String? {
        guard item == .license else { return nil }
        return model.isPro ? L("PILOT") : "PRO"
    }

    private var content: some View {
        ZStack {
            Theme.background
            AviationBackdrop(intensity: 0.65)
            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    VStack(alignment: .leading, spacing: 3) {
                        AireOverline(text: L("Flight deck · %@", AppConfig.company), size: 8.2)
                        Text(section.title)
                            .font(.aireDisplay(22, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(section.subtitle)
                            .font(.aireEditorial(12.5))
                            .foregroundStyle(Theme.textSecondary)
                    }

                    sectionContent
                }
                .padding(22)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch section {
        case .general:
            GeneralSettingsSection()
        case .menuBar:
            MenuBarSettingsSection()
        case .appearance:
            AppearanceSettingsSection()
        case .cleanup:
            CleanupSettingsSection()
        case .alerts:
            AlertsSettingsSection()
        case .license:
            LicenseSettingsSection()
        case .about:
            AboutSettingsSection()
        }
    }
}

// MARK: - Barra lateral

private struct SidebarTabButton: View {
    @EnvironmentObject private var prefs: Preferences
    let section: SettingsSection
    let isSelected: Bool
    let badge: String?
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: section.icon)
                    .font(.system(size: 11, weight: .bold))
                    .frame(width: 17)
                    .foregroundStyle(isSelected ? Theme.brass : Theme.textTertiary)
                Text(section.title)
                    .font(.aireBody(12.2, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? Theme.textPrimary : Theme.textSecondary)
                Spacer(minLength: 2)
                if let badge {
                    ProTag(text: badge)
                }
            }
            .padding(.horizontal, 9)
            .frame(height: 33)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isSelected ? Theme.brass.opacity(0.14) : (hovering ? Theme.hover.opacity(0.75) : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(isSelected ? Theme.brass.opacity(0.5) : Color.clear, lineWidth: 0.9)
            )
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

// MARK: - Piezas comunes de Ajustes

private struct SettingsCardHeader: View {
    let systemImage: String
    let title: String
    let tint: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 24, height: 24)
                .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(tint.opacity(0.13)))
                .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(tint.opacity(0.32), lineWidth: 0.7))
            Text(title)
                .font(.aireDisplay(12.5, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
            Spacer(minLength: 0)
        }
    }
}

private struct SettingsNote: View {
    let systemImage: String
    let text: String
    var tint: Color = Theme.info

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(tint)
                .padding(.top, 1)
            Text(text)
                .font(.aireBody(11, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(1.7)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.surfaceMuted.opacity(0.5)))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Theme.border.opacity(0.6), lineWidth: 0.8))
    }
}

private struct SettingsNumberedStep: View {
    let number: Int
    let text: String
    let tint: Color

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.aireData(9.5, weight: .bold))
                .foregroundStyle(Theme.brassInk)
                .frame(width: 20, height: 20)
                .background(Circle().fill(Theme.brassBright))
            Text(text)
                .font(.aireBody(11.6, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(1.8)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

private struct KeyCap: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.aireLabel(10.5, weight: .bold))
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Theme.surfaceMuted))
            .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(Theme.borderStrong.opacity(0.7), lineWidth: 0.9))
    }
}

/// Aviso de función Pro con botón de compra, usado en las secciones bloqueadas del plan gratuito.
private struct SettingsProBanner: View {
    @EnvironmentObject private var model: AppModel
    let reason: PaywallReason
    let title: String
    let message: String

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Theme.brass.opacity(0.16))
                    .frame(width: 34, height: 34)
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Theme.brass.opacity(0.4), lineWidth: 0.8))
                Image(systemName: "lock.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.brass)
            }
            VStack(alignment: .leading, spacing: 1.5) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.aireDisplay(12, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                    ProTag(text: "PRO")
                }
                Text(message)
                    .font(.aireBody(10.8, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(1.5)
            }
            Spacer(minLength: 4)
            PilotUpgradeButton { model.presentPaywall(reason) }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.brass.opacity(0.075)))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Theme.brass.opacity(0.42), lineWidth: 1))
    }
}

// MARK: - General

private struct GeneralSettingsSection: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences
    @StateObject private var loginItem = LoginItemManager()

    var body: some View {
        VStack(spacing: 13) {
            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "globe", title: L("Language"), tint: Theme.brass)

                SettingRow(
                    L("Interface language"),
                    subtitle: L("English is the primary language. With System selected, Aire uses your Mac's language when available and falls back to English.")
                ) {
                    Picker("", selection: $prefs.language) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.nativeName).tag(language)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(width: 172)
                }
            }
            .cardStyle(padding: 15)

            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "power", title: L("Startup"), tint: Theme.brass)

                SettingRow(L("Open Aire at login"), subtitle: loginItem.statusDetail) {
                    AireSwitch(
                        isOn: Binding(
                            get: { loginItem.isEnabled || loginItem.requiresApproval },
                            set: { loginItem.setEnabled($0) }
                        ),
                        accent: prefs.accent
                    )
                }

                if loginItem.requiresApproval {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.warning)
                        Text(L("macOS requires your approval to open Aire at login."))
                            .font(.aireBody(11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer(minLength: 4)
                        Button(L("Open System Settings")) { loginItem.openSystemSettings() }
                            .buttonStyle(.plain)
                            .font(.aireLabel(9.5, weight: .bold))
                            .foregroundStyle(Theme.brass)
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.warning.opacity(0.09)))
                }

                if let error = loginItem.errorMessage {
                    Text(error)
                        .font(.aireBody(11, weight: .medium))
                        .foregroundStyle(Theme.danger)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .cardStyle(padding: 15)

            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "gauge.with.needle", title: L("Performance"), tint: Theme.brass)

                SettingRow(
                    L("Refresh frequency"),
                    subtitle: L("How often metrics are read while the panel is closed. With the panel open, Aire refreshes every 1.5 s.")
                ) {
                    Picker("", selection: $prefs.refreshInterval) {
                        Text(L("2 seconds")).tag(2.0)
                        Text(L("3 seconds")).tag(3.0)
                        Text(L("5 seconds")).tag(5.0)
                        Text(L("10 seconds")).tag(10.0)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(width: 142)
                }

                DividerLine()

                SettingRow(
                    L("Global shortcut"),
                    subtitle: L("Press ⌥⌘M in any app to open or close Aire.")
                ) {
                    AireSwitch(isOn: $prefs.hotkeyEnabled, accent: prefs.accent)
                }

                DividerLine()

                SettingRow(
                    L("Compact view"),
                    subtitle: L("Shows only the essentials: altimeter, available memory, pressure and the release button. You can switch it from the panel itself."),
                    badge: "PRO"
                ) {
                    AireSwitch(
                        isOn: $prefs.compactMode,
                        accent: prefs.accent,
                        isLocked: !model.isPro,
                        onLockedTap: { model.presentPaywall(.compactMode) }
                    )
                }
            }
            .cardStyle(padding: 15)

            SettingsNote(
                systemImage: "leaf.fill",
                text: L("Aire launches no helper processes to measure: it queries the kernel directly and only reads apps when the panel is open or idle alerts are active."),
                tint: Theme.success
            )
            .cardStyle(padding: 11, cornerRadius: 9, fill: Theme.surface.opacity(0.55))
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            loginItem.refresh()
        }
    }
}

// MARK: - Barra de menús

private struct MenuBarSettingsSection: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences

    private var preview: MenuBarPresentation {
        MenuBarPresentation.make(
            snapshot: model.snapshot,
            display: prefs.menuBarDisplay,
            showIcon: prefs.showMenuBarIcon,
            warningAvailablePercent: prefs.autoRefreshThreshold,
            criticalAvailablePercent: prefs.criticalThreshold
        )
    }

    private var previewColor: Color {
        switch preview.severity {
        case .normal: return Theme.textPrimary
        case .warning: return Theme.warning
        case .critical: return Theme.danger
        }
    }

    private var showIconBinding: Binding<Bool> {
        Binding(
            get: { prefs.showMenuBarIcon || prefs.menuBarDisplay == .iconOnly },
            set: { prefs.showMenuBarIcon = $0 }
        )
    }

    private var criticalBinding: Binding<Double> {
        Binding(
            get: { prefs.criticalThreshold },
            set: { newValue in
                let rounded = min(max(newValue.rounded(), 2), 15)
                prefs.criticalThreshold = rounded
                if prefs.autoRefreshThreshold < rounded {
                    prefs.autoRefreshThreshold = rounded
                }
            }
        )
    }

    private var warningBinding: Binding<Double> {
        Binding(
            get: { prefs.autoRefreshThreshold },
            set: { newValue in
                let rounded = min(max(newValue.rounded(), 5), 30)
                prefs.autoRefreshThreshold = rounded
                if prefs.criticalThreshold > rounded {
                    prefs.criticalThreshold = rounded
                }
            }
        )
    }

    var body: some View {
        VStack(spacing: 13) {
            VStack(alignment: .leading, spacing: 11) {
                SettingsCardHeader(systemImage: "menubar.rectangle", title: L("Menu bar preview"), tint: Theme.brass)

                HStack {
                    Spacer()
                    HStack(spacing: 5) {
                        if preview.showIcon {
                            Image(systemName: "wind")
                                .font(.system(size: 13.5, weight: .bold))
                        }
                        if !preview.title.isEmpty {
                            Text(preview.title)
                                .font(.aireData(12.5, weight: .bold))
                        }
                    }
                    .foregroundStyle(previewColor)
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Theme.surface)
                            .shadow(color: Color.black.opacity(0.10), radius: 4, y: 2)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(Theme.brass.opacity(0.55), lineWidth: 0.9)
                    )
                    Spacer()
                }
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.surfaceMuted.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Theme.border.opacity(0.75), lineWidth: 0.9))

                Text(L("The icon and text turn brass when memory is tight and crimson when it is critical."))
                    .font(.aireEditorial(11.8))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .cardStyle(padding: 15)

            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "textformat.123", title: L("Menu bar content"), tint: Theme.brass)

                if !model.isPro {
                    SettingsProBanner(
                        reason: .menuBarCustomization,
                        title: L("Customize your menu bar"),
                        message: L("Choose format, emblem and warning and critical thresholds.")
                    )
                }

                Picker("", selection: $prefs.menuBarDisplay) {
                    ForEach(MenuBarDisplayMode.allCases, id: \.self) { mode in
                        Text(shortTitle(for: mode)).tag(mode)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .disabled(!model.isPro)

                DividerLine()

                SettingRow(
                    L("Show emblem"),
                    subtitle: L("Shows the Aire mark next to the text. In “Icon only” mode it is always shown."),
                    badge: "PRO"
                ) {
                    AireSwitch(
                        isOn: showIconBinding,
                        accent: prefs.accent,
                        isLocked: !model.isPro,
                        onLockedTap: { model.presentPaywall(.menuBarCustomization) }
                    )
                    .disabled(model.isPro && prefs.menuBarDisplay == .iconOnly)
                }

                DividerLine()

                SettingRow(
                    L("Critical threshold"),
                    subtitle: L("With less than %ld %% of available memory, the icon turns crimson and it is considered critical.", Int(prefs.criticalThreshold)),
                    badge: "PRO"
                ) {
                    HStack(spacing: 10) {
                        Slider(value: criticalBinding, in: 2...15)
                            .frame(width: 140)
                            .tint(Theme.brass)
                            .disabled(!model.isPro)
                        Text("\(Int(prefs.criticalThreshold)) %")
                            .font(.aireData(11.5, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .frame(width: 38, alignment: .trailing)
                    }
                }

                DividerLine()

                SettingRow(
                    L("Low memory warning"),
                    subtitle: L("The icon turns brass with less than %ld %% available. It is the same threshold used by automatic cleanup.", Int(prefs.autoRefreshThreshold)),
                    badge: "PRO"
                ) {
                    HStack(spacing: 10) {
                        Slider(value: warningBinding, in: 5...30)
                            .frame(width: 140)
                            .tint(Theme.brass)
                            .disabled(!model.isPro)
                        Text("\(Int(prefs.autoRefreshThreshold)) %")
                            .font(.aireData(11.5, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .frame(width: 38, alignment: .trailing)
                    }
                }
            }
            .cardStyle(padding: 15)

            SettingsNote(
                systemImage: "info.circle.fill",
                text: L("The critical threshold can never be higher than the warning threshold: if you raise one, Aire adjusts the other automatically.")
            )
            .cardStyle(padding: 11, cornerRadius: 9, fill: Theme.surface.opacity(0.55))
        }
    }

    private func shortTitle(for mode: MenuBarDisplayMode) -> String {
        switch mode {
        case .percentage: return L("Percentage")
        case .used: return L("Used")
        case .available: return L("Available")
        case .iconOnly: return L("Icon only")
        }
    }
}

// MARK: - Apariencia

private struct AppearanceSettingsSection: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences

    var body: some View {
        VStack(spacing: 13) {
            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "circle.lefthalf.filled", title: L("Cockpit theme"), tint: Theme.brass)

                if !model.isPro {
                    SettingsProBanner(
                        reason: .appearanceCustomization,
                        title: L("Cockpit to your taste"),
                        message: L("Parchment and Night themes and the four Pilot Edition pigments.")
                    )
                }

                HStack(spacing: 12) {
                    ForEach(AppAppearance.allCases) { option in
                        AppearancePreviewCard(option: option, isSelected: prefs.appearance == option, accent: prefs.accent) {
                            if model.requirePro(.appearanceCustomization) {
                                prefs.appearance = option
                            }
                        }
                    }
                }
                .opacity(model.isPro ? 1 : 0.62)

                Text(L("“System” follows the macOS appearance. “Parchment” and “Night” lock the cockpit to day or night. The change applies instantly to the panel, windows and menu bar."))
                    .font(.aireEditorial(11.8))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .cardStyle(padding: 15)

            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "paintbrush.fill", title: L("Cockpit pigments"), tint: Theme.brass)

                HStack(spacing: 18) {
                    ForEach(AccentOption.allCases) { option in
                        Button(action: {
                            if model.requirePro(.appearanceCustomization) {
                                prefs.accent = option
                            }
                        }) {
                            VStack(spacing: 6) {
                                ZStack {
                                    Circle()
                                        .fill(option.swatchGradient)
                                        .frame(width: 36, height: 36)
                                        .overlay(Circle().strokeBorder(Theme.brass.opacity(0.5), lineWidth: 0.8))
                                    if prefs.accent == option {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 11.5, weight: .bold))
                                            .foregroundStyle(Color.white)
                                            .shadow(color: Color.black.opacity(0.35), radius: 1.5, y: 1)
                                    }
                                }
                                .padding(4)
                                .overlay(
                                    Circle()
                                        .strokeBorder(prefs.accent == option ? Theme.brass : Color.clear, lineWidth: 1.8)
                                )
                                Text(option.title)
                                    .font(.aireLabel(9.8, weight: prefs.accent == option ? .bold : .medium))
                                    .textCase(.uppercase)
                                    .tracking(0.6)
                                    .foregroundStyle(prefs.accent == option ? Theme.textPrimary : Theme.textSecondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .opacity(model.isPro || prefs.accent == option ? 1 : 0.62)
                        .accessibilityLabel(L("Pigment %@", option.title))
                        .accessibilityAddTraits(prefs.accent == option ? .isSelected : [])
                    }
                    Spacer(minLength: 0)
                }
                Text(L("The pigment tints the altimeter, primary buttons, charts, switches and selected elements."))
                    .font(.aireEditorial(11.8))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .cardStyle(padding: 15)
        }
    }
}

private struct AppearancePreviewCard: View {
    let option: AppAppearance
    let isSelected: Bool
    let accent: AccentOption
    let action: () -> Void
    @State private var hovering = false

    @ViewBuilder
    private var previewBackground: some View {
        switch option {
        case .light:
            Color(hex: 0xEDE1C8)
        case .dark:
            Color(hex: 0x08131C)
        case .system:
            LinearGradient(
                colors: [Color(hex: 0xEDE1C8), Color(hex: 0x08131C)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
    }

    private var cardColor: Color {
        option == .light ? Color(hex: 0xFBF5E6) : Color(hex: 0x132836)
    }

    private var lineColor: Color {
        option == .light ? Color(hex: 0xBFA97D) : Color(hex: 0x4A6470)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    previewBackground
                    VStack(spacing: 6) {
                        HStack(spacing: 5) {
                            Circle().fill(Theme.brassBright).frame(width: 8, height: 8)
                            RoundedRectangle(cornerRadius: 1.5).fill(lineColor).frame(width: 34, height: 4)
                            Spacer()
                            Image(systemName: "wind")
                                .font(.system(size: 7, weight: .bold))
                                .foregroundStyle(Theme.brassBright)
                        }
                        HStack(spacing: 5) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(cardColor)
                                .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(lineColor.opacity(0.6), lineWidth: 0.8))
                                .frame(height: 24)
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(accent.swatchGradient)
                                .frame(width: 38, height: 24)
                        }
                        OrnamentRule(color: Theme.brass.opacity(0.85))
                            .frame(height: 5)
                    }
                    .padding(10)
                }
                .frame(height: 74)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(isSelected ? accent.primary : Theme.border, lineWidth: isSelected ? 2 : 1)
                )

                HStack(spacing: 5) {
                    Image(systemName: isSelected ? "diamond.fill" : "diamond")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(isSelected ? Theme.brass : Theme.textTertiary)
                    Text(option.title)
                        .font(.aireLabel(9.8, weight: isSelected ? .bold : .medium))
                        .textCase(.uppercase)
                        .tracking(0.6)
                        .foregroundStyle(isSelected ? Theme.textPrimary : Theme.textSecondary)
                }
            }
            .padding(7)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(hovering ? Theme.hover.opacity(0.7) : Color.clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .accessibilityLabel(L("Theme %@", option.title))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Limpieza

private struct CleanupSettingsSection: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences

    private var thresholdBinding: Binding<Double> {
        Binding(
            get: { prefs.autoRefreshThreshold },
            set: { newValue in
                let rounded = min(max(newValue.rounded(), 5), 30)
                prefs.autoRefreshThreshold = rounded
                if prefs.criticalThreshold > rounded {
                    prefs.criticalThreshold = rounded
                }
            }
        )
    }

    var body: some View {
        VStack(spacing: 13) {
            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "sparkles", title: L("Automatic copilot"), tint: Theme.brass)

                if !model.isPro {
                    SettingsProBanner(
                        reason: .autoCleanup,
                        title: L("Automatic copilot"),
                        message: L("Threshold cleanup, idle app alerts and flight log.")
                    )
                }

                SettingRow(
                    L("Free memory when it runs low"),
                    subtitle: prefs.autoRefreshEnabled
                        ? L("If available memory drops below the threshold, Aire will purge system caches. macOS may ask for administrator authorization.")
                        : L("Off: Aire will only warn you with the brass or crimson icon, without purging anything on its own."),
                    badge: "PRO"
                ) {
                    AireSwitch(
                        isOn: $prefs.autoRefreshEnabled,
                        accent: prefs.accent,
                        isLocked: !model.isPro,
                        onLockedTap: { model.presentPaywall(.autoCleanup) }
                    )
                }

                DividerLine()

                SettingRow(
                    L("Available memory threshold"),
                    subtitle: L("Used for the brass warning and to decide when to clean automatically. There is a 45 s margin after opening Aire to avoid unexpected warnings at launch."),
                    badge: "PRO"
                ) {
                    HStack(spacing: 10) {
                        Slider(value: thresholdBinding, in: 5...30)
                            .frame(width: 140)
                            .tint(Theme.brass)
                            .disabled(!model.isPro || !prefs.autoRefreshEnabled)
                        Text("\(Int(prefs.autoRefreshThreshold)) %")
                            .font(.aireData(11.5, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .frame(width: 38, alignment: .trailing)
                    }
                }

                DividerLine()

                HStack(spacing: 8) {
                    Text(L("Current status"))
                        .font(.aireBody(12, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text(L("%ld %% available", model.snapshot.availablePercentRounded))
                        .font(.aireData(10.8, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                    StatusPill(severity: model.severity, short: true)
                }

                DividerLine()

                HStack(spacing: 8) {
                    Image(systemName: model.isPro ? "checkmark.seal.fill" : "ticket.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(model.isPro ? Theme.success : Theme.brass)
                    if model.isPro {
                        Text(L("Pilot Edition active: unlimited quick releases and copilot available."))
                            .font(.aireBody(11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    } else {
                        Text(L("Free plan: %ld of 3 quick cache releases left today.", model.remainingFreeCleans))
                            .font(.aireBody(11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer(minLength: 4)
                        PilotUpgradeButton { model.presentPaywall(.autoCleanup) }
                    }
                }
            }
            .cardStyle(padding: 15)

            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "wand.and.stars", title: L("How Aire cleans"), tint: Theme.brass)

                SettingsNumberedStep(
                    number: 1,
                    text: L("Free plan: live monitor, full breakdown, manual app closing and 3 quick cache releases per day. The quota resets at midnight."),
                    tint: Theme.brass
                )
                SettingsNumberedStep(
                    number: 2,
                    text: L("Pilot Edition: unlimited releases, guided deep cleanup, threshold automatic copilot, idle app alerts, notifications and flight log."),
                    tint: Theme.brass
                )
                SettingsNumberedStep(
                    number: 3,
                    text: L("Purge cleanup: runs Apple's utility after asking for administrator authorization. The password is always typed in the macOS dialog; the app never sees it."),
                    tint: Theme.brass
                )
                SettingsNumberedStep(
                    number: 4,
                    text: L("Protection: never closes system apps or apps you have ignored. It never forces a quit unless you ask from the context menu."),
                    tint: Theme.brass
                )
                SettingsNumberedStep(
                    number: 5,
                    text: L("No traces: installs no permanent helpers, modifies no files and only connects to Polar to activate or validate your license."),
                    tint: Theme.brass
                )
            }
            .cardStyle(padding: 15)

            SettingsNote(
                systemImage: "lightbulb.fill",
                text: L("Cache speeds up macOS: purging it does not always make everything faster. Closing a heavy app frees real memory; purging cache only reassigns it. That is why Aire keeps both options separate."),
                tint: Theme.warning
            )
            .cardStyle(padding: 11, cornerRadius: 9, fill: Theme.surface.opacity(0.55))
        }
    }
}

// MARK: - Alertas

private struct AlertsSettingsSection: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined

    var body: some View {
        VStack(spacing: 13) {
            if model.isPro {
                inactiveCard
                notificationsCard
                ignoredCard
            } else {
                SettingsProBanner(
                    reason: .inactiveAlerts,
                    title: L("Idle app alerts"),
                    message: L("Watch apps that have been in the background for too long and close or ignore them with one click.")
                )
                .cardStyle(padding: 11, cornerRadius: 9, fill: Theme.surface.opacity(0.55))
                alertsPreviewCard
            }
        }
        .task {
            await refreshNotificationStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await refreshNotificationStatus() }
        }
    }

    // MARK: Vista previa para el plan gratuito

    private var alertsPreviewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsCardHeader(systemImage: "bell.badge.fill", title: L("How the alert copilot works"), tint: Theme.brass)
            SettingsNumberedStep(number: 1, text: L("Aire measures how long an app has not been in the foreground; it never uses its launch date to alert."), tint: Theme.brass)
            SettingsNumberedStep(number: 2, text: L("It only alerts if the app exceeds the idle time and minimum usage you choose. System and ignored apps never generate alerts."), tint: Theme.brass)
            SettingsNumberedStep(number: 3, text: L("The alert appears inside the panel and, if enabled, also in Notification Center with actions to close or ignore the app."), tint: Theme.brass)
            SettingsNumberedStep(number: 4, text: L("You can set the time, minimum usage and ignored app list from this same section when you activate the Pilot Edition."), tint: Theme.brass)
            OrnamentRule().padding(.vertical, 2)
            Text(L("Included in the Pilot Edition for %@, one-time payment.", FreeTierPolicy.priceLabel))
                .font(.aireEditorial(12))
                .foregroundStyle(Theme.textSecondary)
            AirePrimaryButton(
                title: L("See the Pilot Edition · %@", FreeTierPolicy.priceLabel),
                systemImage: "ticket.fill",
                height: 35,
                fontSize: 11,
                action: { model.presentPaywall(.alertsSettings) }
            )
            .frame(maxWidth: 270)
        }
        .cardStyle(padding: 15)
    }

    // MARK: Apps inactivas

    private var inactiveCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsCardHeader(systemImage: "moon.zzz.fill", title: L("Idle apps"), tint: Theme.brass)

            SettingRow(
                L("Detect idle apps"),
                subtitle: L("An idle app is open but is not the one in the foreground. Aire measures the time since it stopped being active and alerts you if it also uses memory.")
            ) {
                AireSwitch(isOn: $prefs.inactiveAlertsEnabled, accent: prefs.accent)
            }

            DividerLine()

            SettingRow(
                L("Idle time"),
                subtitle: L("How long must pass before an app is considered to be wasting memory.")
            ) {
                Picker("", selection: $prefs.inactivityMinutes) {
                    Text(L("5 minutes")).tag(5.0)
                    Text(L("10 minutes")).tag(10.0)
                    Text(L("15 minutes")).tag(15.0)
                    Text(L("30 minutes")).tag(30.0)
                    Text(L("1 hour")).tag(60.0)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 142)
                .disabled(!prefs.inactiveAlertsEnabled)
                .opacity(prefs.inactiveAlertsEnabled ? 1 : 0.5)
            }

            DividerLine()

            SettingRow(
                L("Minimum usage"),
                subtitle: L("Ignore idle apps that use little memory so alerts don't become annoying.")
            ) {
                Picker("", selection: $prefs.inactiveMinMemoryMB) {
                    Text("100 MB").tag(100.0)
                    Text("250 MB").tag(250.0)
                    Text("500 MB").tag(500.0)
                    Text("1 GB").tag(1000.0)
                    Text("2 GB").tag(2000.0)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 142)
                .disabled(!prefs.inactiveAlertsEnabled)
                .opacity(prefs.inactiveAlertsEnabled ? 1 : 0.5)
            }

            DividerLine()

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.top, 1)
                Text(L("While alerts are active, Aire checks apps every 30 s even when the panel is closed. System apps never generate alerts."))
                    .font(.aireBody(11, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .lineSpacing(1.6)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .cardStyle(padding: 15)
    }

    // MARK: Notificaciones

    private var notificationsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsCardHeader(systemImage: "bell.badge.fill", title: L("Notifications"), tint: Theme.brass)

            SettingRow(
                L("Also notify me outside Aire"),
                subtitle: L("Sends a notification to Notification Center with actions to close or ignore the app. The alert inside the panel always appears.")
            ) {
                AireSwitch(isOn: $prefs.notificationsEnabled, accent: prefs.accent)
            }

            DividerLine()

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("macOS permission"))
                        .font(.aireBody(12.2, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(notificationStatusDetail)
                        .font(.aireBody(11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                notificationPermissionControl
            }
        }
        .cardStyle(padding: 15)
    }

    private var notificationStatusDetail: String {
        switch notificationStatus {
        case .authorized, .provisional:
            return L("Aire can show local notifications on this Mac.")
        case .denied:
            return L("Notification Center alerts are blocked in macOS.")
        case .notDetermined:
            return L("Permission has not been requested yet. It will be requested the first time it is needed.")
        case .ephemeral:
            return L("Temporary permission granted.")
        @unknown default:
            return L("Unknown permission status.")
        }
    }

    @ViewBuilder
    private var notificationPermissionControl: some View {
        switch notificationStatus {
        case .authorized, .provisional:
            HStack(spacing: 5) {
                Circle().fill(Theme.success).frame(width: 6, height: 6)
                Text(L("Granted"))
                    .font(.aireLabel(9.5, weight: .bold))
                    .textCase(.uppercase)
                    .tracking(0.5)
                    .foregroundStyle(Theme.success)
            }
        case .denied:
            AireSecondaryButton(title: L("Open Settings"), systemImage: "arrow.up.right.square", height: 30, fontSize: 10, horizontalPadding: 10) {
                NotificationService.shared.openSystemNotificationSettings()
            }
        case .notDetermined:
            AireSecondaryButton(title: L("Allow…"), systemImage: "bell.fill", tint: Theme.brass, height: 30, fontSize: 10, horizontalPadding: 10) {
                Task {
                    notificationStatus = await NotificationService.shared.requestAuthorization()
                }
            }
        default:
            EmptyView()
        }
    }

    private func refreshNotificationStatus() async {
        notificationStatus = await NotificationService.shared.currentAuthorizationStatus()
    }

    // MARK: Apps ignoradas

    private var ignoredCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                SettingsCardHeader(systemImage: "eye.slash.fill", title: L("Ignored apps"), tint: Theme.brass)
                Text("\(prefs.ignoredBundleIDs.count)")
                    .font(.aireData(9.5, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Theme.surfaceMuted))
            }

            Text(L("Aire will not alert about these apps when they are idle and will not close them in deep cleanup. You can still close them manually whenever you like."))
                .font(.aireBody(11, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(1.7)

            if prefs.ignoredBundleIDs.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                    Text(L("You haven't ignored any app."))
                        .font(.aireBody(11.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                }
                .padding(11)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.surfaceMuted.opacity(0.5)))
            } else {
                VStack(spacing: 3) {
                    ForEach(prefs.ignoredBundleIDs, id: \.self) { bundleID in
                        IgnoredAppRow(bundleID: bundleID) {
                            prefs.removeIgnored(bundleID)
                        }
                    }
                }
            }

            HStack(spacing: 10) {
                AireSecondaryButton(title: L("Add app…"), systemImage: "plus", tint: Theme.brass, height: 31, fontSize: 10.2, horizontalPadding: 11) {
                    addIgnoredApps()
                }
                Text(L("You can also do this from each app's context menu in the control tower."))
                    .font(.aireBody(10.5, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
        }
        .cardStyle(padding: 15)
    }

    private func addIgnoredApps() {
        let panel = NSOpenPanel()
        panel.title = L("Ignore apps")
        panel.message = L("Choose the apps you don't want to receive idle alerts for.")
        panel.prompt = L("Ignore")
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.treatsFilePackagesAsDirectories = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        if panel.runModal() == .OK {
            for url in panel.urls {
                if let bundleID = Bundle(url: url)?.bundleIdentifier, !bundleID.isEmpty {
                    prefs.addIgnored(bundleID)
                }
            }
        }
    }
}

private struct IgnoredAppRow: View {
    let bundleID: String
    let onRemove: () -> Void

    private var info: (name: String, icon: NSImage?) {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            let raw = FileManager.default.displayName(atPath: url.path)
            let name = raw.hasSuffix(".app") ? String(raw.dropLast(4)) : raw
            return (name, NSWorkspace.shared.icon(forFile: url.path))
        }
        return (bundleID, nil)
    }

    var body: some View {
        let details = info
        HStack(spacing: 9) {
            if let icon = details.icon {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 25, height: 25)
            } else {
                Image(systemName: "app.dashed")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .frame(width: 25, height: 25)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(details.name)
                    .font(.aireBody(12, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(bundleID)
                    .font(.aireBody(10, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer(minLength: 6)
            IconButton(systemImage: "trash", help: L("Stop ignoring %@", details.name), size: 26, tint: Theme.textSecondary, action: onRemove)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Theme.surfaceMuted.opacity(0.45)))
    }
}

// MARK: - Licencia

private struct LicenseSettingsSection: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences
    @State private var keyText = ""

    private var storedCredentialsExist: Bool {
        LicenseManager.hasStoredCredentials
    }

    var body: some View {
        VStack(spacing: 13) {
            if let info = model.licenseInfo {
                activeLicenseCard(info)
            } else {
                freePlanCard
            }
            activationCard
            legalCard
        }
    }

    // MARK: Licencia activa

    private func activeLicenseCard(_ info: LicenseInfo) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                BrandMark(size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    AireOverline(text: L("Pilot Edition · Perpetual license"), size: 8.2)
                    Text(L("Clear skies, pilot!"))
                        .font(.aireDisplay(20, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(L("Aire is unlocked on this Mac."))
                        .font(.aireEditorial(12.2))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 4)
                ProTag(text: L("ACTIVE"))
            }

            OrnamentRule()

            VStack(spacing: 8) {
                licenseInfoRow(L("Licensee"), info.email.isEmpty ? L("Polar account") : info.email)
                licenseInfoRow(L("This Mac"), L("Activation %@…", String(info.activationID.prefix(8))))
                licenseInfoRow(L("Last validation"), Self.dateFormatter.string(from: info.lastValidatedAt))
                licenseInfoRow(L("Offline grace"), L("%ld of %ld days remaining", LicenseManager.offlineGraceDaysRemaining(since: info.lastValidatedAt), AppConfig.offlineGraceDays))
                licenseInfoRow(L("Included computers"), L("Up to %ld Macs with the same key", AppConfig.activationLimit))
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.surfaceMuted.opacity(0.45)))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Theme.border.opacity(0.7), lineWidth: 0.8))

            if let message = model.licenseActionMessage {
                feedback(message, isError: true)
            }

            HStack(spacing: 8) {
                AireSecondaryButton(title: L("Revalidate now"), systemImage: "arrow.clockwise", height: 32, fontSize: 10.2, horizontalPadding: 11) {
                    Task { await model.revalidateLicense() }
                }
                .disabled(model.isLicenseBusy)
                AireSecondaryButton(title: L("Deactivate this Mac"), systemImage: "rectangle.portrait.and.arrow.right", tint: Theme.danger, height: 32, fontSize: 10.2, horizontalPadding: 11) {
                    Task { await model.deactivateLicense() }
                }
                .disabled(model.isLicenseBusy)
                if model.isLicenseBusy {
                    DecoSpinner(color: Theme.brass, lineWidth: 1.6)
                        .frame(width: 13, height: 13)
                }
                Spacer(minLength: 0)
            }

            Text(L("Deactivating this Mac releases the activation in Polar so you can use the same key on another computer. The key and validation date are stored in the macOS Keychain."))
                .font(.aireBody(10.5, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .lineSpacing(1.6)
                .fixedSize(horizontal: false, vertical: true)
        }
        .cardStyle(padding: 15)
    }

    private func licenseInfoRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title.uppercased())
                .font(.aireLabel(8, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(Theme.textTertiary)
                .frame(width: 132, alignment: .leading)
            Text(value)
                .font(.aireBody(11.4, weight: .medium))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 0)
        }
    }

    // MARK: Plan gratuito

    private var freePlanCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                BrandMark(size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    AireOverline(text: L("Free plan"), size: 8.2)
                    Text(L("Your cockpit is ready for its first flight"))
                        .font(.aireDisplay(18.5, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(L("Includes menu bar monitor, altimeter, full breakdown, manual app closing and %ld quick cache releases per day.", FreeTierPolicy.dailyQuickCleanLimit))
                        .font(.aireEditorial(12))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(1.8)
                }
            }

            OrnamentRule()

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(FreeTierPolicy.priceLabel)
                        .font(.aireDisplay(36, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(L("ONE-TIME PAYMENT · NO SUBSCRIPTION"))
                        .font(.aireLabel(7.8, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(Theme.brass)
                }
                .frame(width: 172, alignment: .leading)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        ProTag(text: L("PILOT EDITION"))
                        Text(L("UP TO %ld MACS", AppConfig.activationLimit))
                            .font(.aireLabel(8, weight: .bold))
                            .tracking(0.9)
                            .foregroundStyle(Theme.brass)
                    }
                    Text(L("Unlimited releases · Guided deep cleanup · Automatic copilot · Idle alerts and notifications · Flight log · Themes, pigments and compact mode."))
                        .font(.aireBody(10.7, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineSpacing(1.6)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(11)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.surfaceRaised))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Theme.brass.opacity(0.65), lineWidth: 1))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Theme.brass.opacity(0.25), lineWidth: 0.6).padding(3))

            HStack(spacing: 8) {
                AirePrimaryButton(title: L("Buy license · %@", FreeTierPolicy.priceLabel), systemImage: "ticket.fill", height: 37, fontSize: 11.2, action: openPurchasePage)
                    .frame(maxWidth: 280)
                Text(L("Opens the TarsisTools website with Polar's secure checkout. You'll receive your AIRE-… key by email."))
                    .font(.aireBody(10.3, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .lineSpacing(1.5)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: 640, alignment: .leading)
        }
        .cardStyle(padding: 15)
    }

    // MARK: Activación de clave

    private var activationCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            SettingsCardHeader(systemImage: "key.fill", title: L("Activate Polar key"), tint: Theme.brass)

            if model.needsLicenseRevalidation || (model.licenseInfo == nil && storedCredentialsExist) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.warning)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L("Your saved license needs to be checked with Polar"))
                            .font(.aireBody(11.8, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(L("The %ld-day offline grace has expired or the Mac's date changed. Click “Revalidate now” with an Internet connection to recover the Pilot Edition without re-entering the key.", AppConfig.offlineGraceDays))
                            .font(.aireBody(10.7, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .lineSpacing(1.6)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.warning.opacity(0.09)))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Theme.warning.opacity(0.32), lineWidth: 0.8))
            }

            Text(L("If you already bought the Pilot Edition, paste the key starting with AIRE- that you received by email or will find in the Polar Customer Portal. It will be activated on this Mac and saved in the Keychain."))
                .font(.aireBody(11.2, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(1.7)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                HStack(spacing: 7) {
                    Image(systemName: "key.horizontal.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.brass)
                    TextField("AIRE-XXXX-XXXX-XXXX", text: $keyText)
                        .textFieldStyle(.plain)
                        .font(.aireData(12, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .onSubmit { submitKey() }
                    if !keyText.isEmpty {
                        Button(action: { keyText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Theme.textTertiary)
                        }
                        .buttonStyle(.plain)
                        .help(L("Clear key"))
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 36)
                .frame(maxWidth: 360)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Theme.surfaceRaised))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Theme.borderStrong.opacity(0.75), lineWidth: 1))

                AirePrimaryButton(
                    title: L("Activate license"),
                    systemImage: "checkmark.seal.fill",
                    isWorking: model.isLicenseBusy,
                    height: 36,
                    fontSize: 10.8,
                    action: submitKey
                )
                .frame(width: 176)
                .disabled(keyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || model.isLicenseBusy)
                .opacity(keyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1)

                if (model.needsLicenseRevalidation || storedCredentialsExist) && model.licenseInfo == nil {
                    AireSecondaryButton(title: L("Revalidate now"), systemImage: "arrow.clockwise", height: 36, fontSize: 10.5, horizontalPadding: 11) {
                        Task { await model.revalidateLicense() }
                    }
                    .disabled(model.isLicenseBusy)
                }
                Spacer(minLength: 0)
            }

            if let message = model.licenseActionMessage {
                feedback(message, isError: true)
            }

            Text(L("Validation is performed against Polar's public license API (api.polar.sh). Offline, the license stays active for %ld days from the last check. Key problems? Email %@.", AppConfig.offlineGraceDays, AppConfig.supportEmail))
                .font(.aireBody(10.4, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .lineSpacing(1.6)
                .fixedSize(horizontal: false, vertical: true)
        }
        .cardStyle(padding: 15)
    }

    private var legalCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Image(systemName: "building.columns.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.brass)
                Text(L("Protected purchase · Polar Software, Inc. (Merchant of Record)"))
                    .font(.aireBody(11.8, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
            Text(L("Polar acts as the legal seller and Merchant of Record: it processes payment, calculates applicable taxes, issues the receipt and delivers the license key. Launch price: %@ in euros, one-time payment. Voluntary 14-day refund under the TarsisTools refund policy. Technical support: %@.", FreeTierPolicy.priceLabel, AppConfig.supportEmail))
                .font(.aireBody(10.8, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(1.7)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                AireSecondaryButton(title: L("Terms of Sale"), systemImage: "doc.text", height: 29, fontSize: 9.6, horizontalPadding: 10) { openWeb("legal/terms.html") }
                AireSecondaryButton(title: L("Privacy"), systemImage: "hand.raised", height: 29, fontSize: 9.6, horizontalPadding: 10) { openWeb("legal/privacy.html") }
                AireSecondaryButton(title: L("Refunds"), systemImage: "arrow.uturn.backward", height: 29, fontSize: 9.6, horizontalPadding: 10) { openWeb("legal/refunds.html") }
                AireSecondaryButton(title: L("Support"), systemImage: "envelope", height: 29, fontSize: 9.6, horizontalPadding: 10) {
                    if let url = URL(string: "mailto:\(AppConfig.supportEmail)") { NSWorkspace.shared.open(url) }
                }
            }
        }
        .cardStyle(padding: 15)
    }

    private func feedback(_ message: String, isError: Bool) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(isError ? Theme.danger : Theme.success)
                .padding(.top, 1)
            Text(message)
                .font(.aireBody(11, weight: .medium))
                .foregroundStyle(isError ? Theme.danger : Theme.success)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill((isError ? Theme.danger : Theme.success).opacity(0.08)))
    }

    private func submitKey() {
        let trimmed = keyText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !model.isLicenseBusy else { return }
        Task {
            let success = await model.activateLicense(trimmed)
            if success { keyText = "" }
        }
    }

    private func openPurchasePage() {
        if let url = URL(string: AppConfig.purchaseURL) { NSWorkspace.shared.open(url) }
    }

    private func openWeb(_ path: String) {
        if let url = URL(string: "https://tarsis-tools-web.tarsistools.workers.dev/" + path) {
            NSWorkspace.shared.open(url)
        }
    }

    private static var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = L10n.locale
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }
}

// MARK: - Acerca de

private struct AboutSettingsSection: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences
    @State private var showResetConfirm = false

    var body: some View {
        VStack(spacing: 13) {
            VStack(spacing: 8) {
                BrandMark(size: 68)
                    .padding(.top, 2)
                AireOverline(text: L("TarsisTools · Aeronautics of memory"), size: 8.2)
                Text("Aire")
                    .font(.aireDisplay(23, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(L("%@ · Pilot Edition", AppInfo.versionLine))
                    .font(.aireBody(10.8, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                Text(L("Your Mac, with room to breathe."))
                    .font(.aireEditorial(14, weight: .semibold))
                    .foregroundStyle(Theme.oxblood)
                Text(L("A memory monitor and optimizer for macOS with a 1920s aviation cockpit. See where your RAM goes, spot idle apps and purge caches only when you need to. A generous free plan and a one-time Pilot Edition."))
                    .font(.aireBody(11.6, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(1.8)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 10)
            }
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Theme.border, lineWidth: 1.1))
            .overlay(RoundedRectangle(cornerRadius: 7.5, style: .continuous).strokeBorder(Theme.brass.opacity(0.3), lineWidth: 0.6).padding(3.5))

            HStack(alignment: .top, spacing: 10) {
                AboutFeatureCard(systemImage: "lock.shield.fill", title: L("100 % local"), text: L("No accounts, telemetry or ads. Polar only for licenses."), tint: Theme.success, brass: Theme.brass)
                AboutFeatureCard(systemImage: "cpu", title: L("Native"), text: L("Swift, SwiftUI and AppKit. No Electron or external dependencies."), tint: Theme.brass, brass: Theme.brass)
                AboutFeatureCard(systemImage: "bolt.fill", title: L("Efficient"), text: L("Reads the kernel directly, without launching top or ps."), tint: Theme.oxblood, brass: Theme.brass)
            }

            VStack(alignment: .leading, spacing: 11) {
                SettingsCardHeader(systemImage: "keyboard.fill", title: L("Cockpit shortcuts"), tint: Theme.brass)
                shortcutRow(L("Open or close Aire"), keys: ["⌥", "⌘", "M"])
                shortcutRow(L("Open Settings"), keys: ["⌘", ","])
                shortcutRow(L("Close the active window"), keys: ["⌘", "W"])
                shortcutRow(L("Quit Aire"), keys: ["⌘", "Q"])
            }
            .cardStyle(padding: 15)

            VStack(alignment: .leading, spacing: 9) {
                SettingsCardHeader(systemImage: "hand.raised.fill", title: L("Privacy and attribution"), tint: Theme.brass)
                Text(L("Aire is a work by TarsisTools. It sends no telemetry data, includes no analytics or advertising and requires no Accessibility permissions. Your preferences are stored only on your Mac. Network connections happen only to check for updates (Sparkle/GitHub) and when you activate, revalidate or deactivate a license against Polar's API; purchases are processed by Polar Software, Inc. as Merchant of Record. Cache cleanup uses the purge utility included in macOS and always asks for your authorization."))
                    .font(.aireBody(11.2, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .lineSpacing(1.8)
                    .fixedSize(horizontal: false, vertical: true)
                Text(L("© 2026 TarsisTools · Aire · Support: %@", AppConfig.supportEmail))
                    .font(.aireBody(10.2, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
            .cardStyle(padding: 15)

            HStack(spacing: 8) {
                AireSecondaryButton(
                    title: L("Check for Updates…"),
                    systemImage: "arrow.down.circle",
                    tint: Theme.brass,
                    height: 31,
                    fontSize: 10.2,
                    action: { UpdaterController.shared.checkForUpdates() }
                )
                AireSecondaryButton(
                    title: L("Open Tarsis Tools website"),
                    systemImage: "globe",
                    tint: Theme.brass,
                    height: 31,
                    fontSize: 10.2,
                    action: {
                        if let url = URL(string: AppConfig.companyWebsite) {
                            NSWorkspace.shared.open(url)
                        }
                    }
                )
                Spacer()
            }
            .padding(.horizontal, 2)

            HStack {
                AireSecondaryButton(
                    title: L("Reset all settings"),
                    systemImage: "arrow.counterclockwise",
                    tint: Theme.danger,
                    height: 31,
                    fontSize: 10.2,
                    action: { showResetConfirm = true }
                )
                Spacer()
                Text(L("Made for macOS 13 or later"))
                    .font(.aireBody(10.2, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.horizontal, 2)
        }
        .alert(L("Reset settings?"), isPresented: $showResetConfirm) {
            Button(L("Cancel"), role: .cancel) {}
            Button(L("Reset"), role: .destructive) { prefs.reset() }
        } message: {
            Text(L("Aire's default settings will be restored. The license, launch at login and macOS permissions are not changed."))
        }
    }

    private func shortcutRow(_ title: String, keys: [String]) -> some View {
        HStack {
            Text(title)
                .font(.aireBody(11.8, weight: .medium))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            HStack(spacing: 4) {
                ForEach(keys, id: \.self) { key in
                    KeyCap(text: key)
                }
            }
        }
    }
}

private struct AboutFeatureCard: View {
    let systemImage: String
    let title: String
    let text: String
    let tint: Color
    let brass: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 27, height: 27)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(tint.opacity(0.12)))
                .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(tint.opacity(0.3), lineWidth: 0.7))
            Text(title.uppercased())
                .font(.aireLabel(9.4, weight: .bold))
                .tracking(0.7)
                .foregroundStyle(Theme.textPrimary)
            Text(text)
                .font(.aireBody(10.4, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(1.6)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Theme.border, lineWidth: 1))
    }
}
