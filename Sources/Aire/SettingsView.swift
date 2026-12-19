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
        case .general: return "General"
        case .menuBar: return "Barra de menús"
        case .appearance: return "Apariencia"
        case .cleanup: return "Limpieza"
        case .alerts: return "Alertas"
        case .license: return "Licencia"
        case .about: return "Acerca de"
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
        case .general: return "Inicio, rendimiento y atajo de teclado."
        case .menuBar: return "Elige qué información ves siempre a mano."
        case .appearance: return "Temas Pergamino y Nocturno y pigmentos de cabina."
        case .cleanup: return "Controla cuándo y cómo se libera la memoria."
        case .alerts: return "Avisos de apps inactivas y lista de ignoradas."
        case .license: return "Edición Piloto, compra y activación de tu clave Polar."
        case .about: return "Información, privacidad y atajos."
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
                    Text("Aire de TarsisTools")
                        .font(.aireDisplay(12.5, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text("AJUSTES DE VUELO")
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
                Text("Aire de TarsisTools")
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
        return model.isPro ? "PILOTO" : "PRO"
    }

    private var content: some View {
        ZStack {
            Theme.background
            AviationBackdrop(intensity: 0.65)
            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    VStack(alignment: .leading, spacing: 3) {
                        AireOverline(text: "Cabina de mando · \(AppConfig.company)", size: 8.2)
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
                SettingsCardHeader(systemImage: "power", title: "Inicio", tint: Theme.brass)

                SettingRow("Abrir Aire de TarsisTools al iniciar sesión", subtitle: loginItem.statusDetail) {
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
                        Text("macOS pide tu aprobación para abrir Aire de TarsisTools al iniciar sesión.")
                            .font(.aireBody(11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer(minLength: 4)
                        Button("Abrir Ajustes del Sistema") { loginItem.openSystemSettings() }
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
                SettingsCardHeader(systemImage: "gauge.with.needle", title: "Rendimiento", tint: Theme.brass)

                SettingRow(
                    "Frecuencia de actualización",
                    subtitle: "Cada cuánto se leen las métricas con el panel cerrado. Con el panel abierto, Aire de TarsisTools actualiza cada 1,5 s."
                ) {
                    Picker("", selection: $prefs.refreshInterval) {
                        Text("2 segundos").tag(2.0)
                        Text("3 segundos").tag(3.0)
                        Text("5 segundos").tag(5.0)
                        Text("10 segundos").tag(10.0)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(width: 142)
                }

                DividerLine()

                SettingRow(
                    "Atajo global",
                    subtitle: "Pulsa ⌥⌘M en cualquier app para abrir o cerrar Aire de TarsisTools."
                ) {
                    AireSwitch(isOn: $prefs.hotkeyEnabled, accent: prefs.accent)
                }

                DividerLine()

                SettingRow(
                    "Vista compacta",
                    subtitle: "Muestra solo lo esencial: altímetro, memoria disponible, presión y el botón de liberar. Puedes cambiarla desde el propio panel.",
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
                text: "Aire de TarsisTools no lanza procesos auxiliares para medir: consulta el kernel directamente y solo lee las apps cuando el panel está abierto o cuando los avisos de inactividad están activos.",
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
                SettingsCardHeader(systemImage: "menubar.rectangle", title: "Vista previa en la barra de menús", tint: Theme.brass)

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

                Text("El icono y el texto pasan a tono latón cuando la memoria está justa y a granate cuando es crítica.")
                    .font(.aireEditorial(11.8))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .cardStyle(padding: 15)

            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "textformat.123", title: "Contenido de la barra", tint: Theme.brass)

                if !model.isPro {
                    SettingsProBanner(
                        reason: .menuBarCustomization,
                        title: "Personaliza tu barra de menús",
                        message: "Elige formato, emblema y umbrales de aviso y crítico."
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
                    "Mostrar emblema",
                    subtitle: "Acompaña al texto con la marca de Aire. En modo «Solo icono» siempre se muestra.",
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
                    "Umbral crítico",
                    subtitle: "Con menos de \(Int(prefs.criticalThreshold)) % de memoria disponible, el icono pasa a granate y se considera crítico.",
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
                    "Aviso de memoria baja",
                    subtitle: "El icono pasa a latón con menos de \(Int(prefs.autoRefreshThreshold)) % disponible. Es el mismo umbral que usa la limpieza automática.",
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
                text: "El umbral crítico nunca puede ser mayor que el umbral de aviso: si subes uno, Aire de TarsisTools ajusta el otro automáticamente."
            )
            .cardStyle(padding: 11, cornerRadius: 9, fill: Theme.surface.opacity(0.55))
        }
    }

    private func shortTitle(for mode: MenuBarDisplayMode) -> String {
        switch mode {
        case .percentage: return "Porcentaje"
        case .used: return "Usado"
        case .available: return "Disponible"
        case .iconOnly: return "Solo icono"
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
                SettingsCardHeader(systemImage: "circle.lefthalf.filled", title: "Tema de cabina", tint: Theme.brass)

                if !model.isPro {
                    SettingsProBanner(
                        reason: .appearanceCustomization,
                        title: "Cabina a tu gusto",
                        message: "Temas Pergamino y Nocturno y los cuatro pigmentos de la Edición Piloto."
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

                Text("«Sistema» sigue la apariencia de macOS. «Pergamino» y «Nocturno» fijan la cabina en día o noche. El cambio se aplica al instante en el panel, las ventanas y la barra de menús.")
                    .font(.aireEditorial(11.8))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .cardStyle(padding: 15)

            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "paintbrush.fill", title: "Pigmentos de cabina", tint: Theme.brass)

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
                        .accessibilityLabel("Pigmento \(option.title)")
                        .accessibilityAddTraits(prefs.accent == option ? .isSelected : [])
                    }
                    Spacer(minLength: 0)
                }
                Text("El pigmento tiñe el altímetro, los botones principales, las gráficas, los interruptores y los elementos seleccionados.")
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
        .accessibilityLabel("Tema \(option.title)")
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
                SettingsCardHeader(systemImage: "sparkles", title: "Copiloto automático", tint: Theme.brass)

                if !model.isPro {
                    SettingsProBanner(
                        reason: .autoCleanup,
                        title: "Copiloto automático",
                        message: "Limpieza por umbral, avisos de apps inactivas y bitácora de vuelo."
                    )
                }

                SettingRow(
                    "Liberar cuando la memoria esté baja",
                    subtitle: prefs.autoRefreshEnabled
                        ? "Si la memoria disponible baja del umbral, Aire de TarsisTools vaciará las cachés del sistema. macOS puede pedirte autorización de administrador."
                        : "Desactivado: Aire de TarsisTools solo te avisará con el icono de latón o granate, sin vaciar nada por su cuenta.",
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
                    "Umbral de memoria disponible",
                    subtitle: "Se usa para el aviso de latón y para decidir cuándo limpiar automáticamente. Hay un margen de 45 s tras abrir Aire para evitar avisos inesperados al arrancar.",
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
                    Text("Estado actual")
                        .font(.aireBody(12, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(model.snapshot.availablePercentRounded) % disponible")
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
                        Text("Edición Piloto activa: liberaciones rápidas ilimitadas y copiloto disponible.")
                            .font(.aireBody(11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    } else {
                        Text("Plan gratuito: te quedan \(model.remainingFreeCleans) de 3 liberaciones rápidas de caché hoy.")
                            .font(.aireBody(11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer(minLength: 4)
                        PilotUpgradeButton { model.presentPaywall(.autoCleanup) }
                    }
                }
            }
            .cardStyle(padding: 15)

            VStack(alignment: .leading, spacing: 12) {
                SettingsCardHeader(systemImage: "wand.and.stars", title: "Cómo limpia Aire de TarsisTools", tint: Theme.brass)

                SettingsNumberedStep(
                    number: 1,
                    text: "Plan gratuito: monitor en vivo, desglose completo, cierre manual de apps y 3 liberaciones rápidas de caché al día. La cuota se reinicia a medianoche.",
                    tint: Theme.brass
                )
                SettingsNumberedStep(
                    number: 2,
                    text: "Edición Piloto: liberaciones ilimitadas, limpieza profunda guiada, copiloto automático por umbral, avisos de apps inactivas, notificaciones y bitácora de vuelo.",
                    tint: Theme.brass
                )
                SettingsNumberedStep(
                    number: 3,
                    text: "Limpieza con purge: ejecuta la utilidad de Apple tras pedirte autorización de administrador. La contraseña se escribe siempre en el diálogo de macOS; la app nunca la ve.",
                    tint: Theme.brass
                )
                SettingsNumberedStep(
                    number: 4,
                    text: "Protección: nunca cierra apps del sistema ni las que hayas ignorado. Tampoco fuerza el cierre salvo que lo pidas desde el menú contextual.",
                    tint: Theme.brass
                )
                SettingsNumberedStep(
                    number: 5,
                    text: "Sin rastros: no instala ayudantes permanentes, no modifica archivos y solo se conecta a Polar para activar o validar tu licencia.",
                    tint: Theme.brass
                )
            }
            .cardStyle(padding: 15)

            SettingsNote(
                systemImage: "lightbulb.fill",
                text: "La caché acelera macOS: vaciarla no siempre hace que todo vaya más rápido. Cerrar una app pesada libera memoria real; vaciar la caché solo la reasigna. Por eso Aire separa ambas opciones.",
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
                    title: "Alertas de apps inactivas",
                    message: "Vigila las apps que llevan demasiado tiempo en segundo plano y ciérralas o ignóralas con un clic."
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
            SettingsCardHeader(systemImage: "bell.badge.fill", title: "Cómo funciona el copiloto de alertas", tint: Theme.brass)
            SettingsNumberedStep(number: 1, text: "Aire de TarsisTools mide cuánto tiempo lleva una app sin ser la que tienes en primer plano; nunca usa su fecha de lanzamiento para alertar.", tint: Theme.brass)
            SettingsNumberedStep(number: 2, text: "Solo avisa si la app supera el tiempo de inactividad y el consumo mínimo que elijas. Las apps del sistema y las ignoradas nunca generan avisos.", tint: Theme.brass)
            SettingsNumberedStep(number: 3, text: "El aviso aparece dentro del panel y, si lo activas, también en el Centro de notificaciones con acciones para cerrar la app o ignorarla.", tint: Theme.brass)
            SettingsNumberedStep(number: 4, text: "Puedes configurar el tiempo, el consumo mínimo y la lista de apps ignoradas desde esta misma sección al activar la Edición Piloto.", tint: Theme.brass)
            OrnamentRule().padding(.vertical, 2)
            Text("Incluido en la Edición Piloto por \(FreeTierPolicy.priceLabel), pago único.")
                .font(.aireEditorial(12))
                .foregroundStyle(Theme.textSecondary)
            AirePrimaryButton(
                title: "Ver la Edición Piloto · \(FreeTierPolicy.priceLabel)",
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
            SettingsCardHeader(systemImage: "moon.zzz.fill", title: "Apps inactivas", tint: Theme.brass)

            SettingRow(
                "Detectar apps inactivas",
                subtitle: "Una app inactiva está abierta pero no es la que tienes en primer plano. Aire de TarsisTools mide el tiempo desde que deja de estar activa y te avisa si además consume memoria."
            ) {
                AireSwitch(isOn: $prefs.inactiveAlertsEnabled, accent: prefs.accent)
            }

            DividerLine()

            SettingRow(
                "Tiempo de inactividad",
                subtitle: "Cuánto tiempo debe pasar antes de considerar que una app está desperdiciando memoria."
            ) {
                Picker("", selection: $prefs.inactivityMinutes) {
                    Text("5 minutos").tag(5.0)
                    Text("10 minutos").tag(10.0)
                    Text("15 minutos").tag(15.0)
                    Text("30 minutos").tag(30.0)
                    Text("1 hora").tag(60.0)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 142)
                .disabled(!prefs.inactiveAlertsEnabled)
                .opacity(prefs.inactiveAlertsEnabled ? 1 : 0.5)
            }

            DividerLine()

            SettingRow(
                "Consumo mínimo",
                subtitle: "Ignora las apps inactivas que usan poca memoria para no generar avisos molestos."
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
                Text("Mientras los avisos estén activos, Aire de TarsisTools revisa las apps cada 30 s aunque el panel esté cerrado. Las apps del sistema nunca generan avisos.")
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
            SettingsCardHeader(systemImage: "bell.badge.fill", title: "Notificaciones", tint: Theme.brass)

            SettingRow(
                "Avisarme también fuera de Aire",
                subtitle: "Envía una notificación al Centro de notificaciones con acciones para cerrar la app o ignorarla. El aviso dentro del panel aparece siempre."
            ) {
                AireSwitch(isOn: $prefs.notificationsEnabled, accent: prefs.accent)
            }

            DividerLine()

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Permiso de macOS")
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
            return "Aire de TarsisTools puede mostrar notificaciones locales en este Mac."
        case .denied:
            return "Los avisos del Centro de notificaciones están bloqueados en macOS."
        case .notDetermined:
            return "Todavía no se ha pedido permiso. Se pedirá la primera vez que haga falta."
        case .ephemeral:
            return "Permiso temporal concedido."
        @unknown default:
            return "Estado de permiso desconocido."
        }
    }

    @ViewBuilder
    private var notificationPermissionControl: some View {
        switch notificationStatus {
        case .authorized, .provisional:
            HStack(spacing: 5) {
                Circle().fill(Theme.success).frame(width: 6, height: 6)
                Text("Concedido")
                    .font(.aireLabel(9.5, weight: .bold))
                    .textCase(.uppercase)
                    .tracking(0.5)
                    .foregroundStyle(Theme.success)
            }
        case .denied:
            AireSecondaryButton(title: "Abrir Ajustes", systemImage: "arrow.up.right.square", height: 30, fontSize: 10, horizontalPadding: 10) {
                NotificationService.shared.openSystemNotificationSettings()
            }
        case .notDetermined:
            AireSecondaryButton(title: "Permitir…", systemImage: "bell.fill", tint: Theme.brass, height: 30, fontSize: 10, horizontalPadding: 10) {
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
                SettingsCardHeader(systemImage: "eye.slash.fill", title: "Apps ignoradas", tint: Theme.brass)
                Text("\(prefs.ignoredBundleIDs.count)")
                    .font(.aireData(9.5, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Theme.surfaceMuted))
            }

            Text("Aire de TarsisTools no avisará de estas apps cuando estén inactivas y tampoco las cerrará en la limpieza profunda. Puedes seguir cerrándolas a mano cuando quieras.")
                .font(.aireBody(11, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(1.7)

            if prefs.ignoredBundleIDs.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                    Text("No has ignorado ninguna app.")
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
                AireSecondaryButton(title: "Añadir app…", systemImage: "plus", tint: Theme.brass, height: 31, fontSize: 10.2, horizontalPadding: 11) {
                    addIgnoredApps()
                }
                Text("También desde el menú contextual de cada app en la torre de control.")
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
        panel.title = "Ignorar apps"
        panel.message = "Elige las apps de las que no quieres recibir avisos de inactividad."
        panel.prompt = "Ignorar"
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
            IconButton(systemImage: "trash", help: "Dejar de ignorar \(details.name)", size: 26, tint: Theme.textSecondary, action: onRemove)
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
                    AireOverline(text: "Edición Piloto · Licencia perpetua", size: 8.2)
                    Text("¡Buen viento, piloto!")
                        .font(.aireDisplay(20, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Aire de TarsisTools está desbloqueado en este Mac.")
                        .font(.aireEditorial(12.2))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 4)
                ProTag(text: "ACTIVA")
            }

            OrnamentRule()

            VStack(spacing: 8) {
                licenseInfoRow("Titular", info.email.isEmpty ? "Cuenta de Polar" : info.email)
                licenseInfoRow("Este Mac", "Activación \(String(info.activationID.prefix(8)))…")
                licenseInfoRow("Última validación", Self.dateFormatter.string(from: info.lastValidatedAt))
                licenseInfoRow("Gracia sin conexión", "\(LicenseManager.offlineGraceDaysRemaining(since: info.lastValidatedAt)) de \(AppConfig.offlineGraceDays) días restantes")
                licenseInfoRow("Equipos incluidos", "Hasta \(AppConfig.activationLimit) Macs con la misma clave")
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.surfaceMuted.opacity(0.45)))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Theme.border.opacity(0.7), lineWidth: 0.8))

            if let message = model.licenseActionMessage {
                feedback(message, isError: true)
            }

            HStack(spacing: 8) {
                AireSecondaryButton(title: "Revalidar ahora", systemImage: "arrow.clockwise", height: 32, fontSize: 10.2, horizontalPadding: 11) {
                    Task { await model.revalidateLicense() }
                }
                .disabled(model.isLicenseBusy)
                AireSecondaryButton(title: "Desactivar este Mac", systemImage: "rectangle.portrait.and.arrow.right", tint: Theme.danger, height: 32, fontSize: 10.2, horizontalPadding: 11) {
                    Task { await model.deactivateLicense() }
                }
                .disabled(model.isLicenseBusy)
                if model.isLicenseBusy {
                    DecoSpinner(color: Theme.brass, lineWidth: 1.6)
                        .frame(width: 13, height: 13)
                }
                Spacer(minLength: 0)
            }

            Text("Al desactivar este Mac, la activación se libera en Polar para que puedas usar la misma clave en otro equipo. La clave y la fecha de validación se guardan en el Llavero de macOS.")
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
                    AireOverline(text: "Plan gratuito", size: 8.2)
                    Text("Tu cabina está lista para el primer vuelo")
                        .font(.aireDisplay(18.5, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Incluye monitor en la barra de menús, altímetro, desglose completo, cierre manual de apps y \(FreeTierPolicy.dailyQuickCleanLimit) liberaciones rápidas de caché al día.")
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
                    Text("PAGO ÚNICO · SIN SUSCRIPCIÓN")
                        .font(.aireLabel(7.8, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(Theme.brass)
                }
                .frame(width: 172, alignment: .leading)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        ProTag(text: "EDICIÓN PILOTO")
                        Text("HASTA \(AppConfig.activationLimit) MACS")
                            .font(.aireLabel(8, weight: .bold))
                            .tracking(0.9)
                            .foregroundStyle(Theme.brass)
                    }
                    Text("Liberaciones ilimitadas · Limpieza profunda guiada · Copiloto automático · Avisos de inactividad y notificaciones · Bitácora de vuelo · Temas, pigmentos y modo compacto.")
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
                AirePrimaryButton(title: "Comprar licencia · \(FreeTierPolicy.priceLabel)", systemImage: "ticket.fill", height: 37, fontSize: 11.2, action: openPurchasePage)
                    .frame(maxWidth: 280)
                Text("Se abre la web de TarsisTools con el checkout seguro de Polar. Recibirás tu clave AIRE-… por correo.")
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
            SettingsCardHeader(systemImage: "key.fill", title: "Activar clave de Polar", tint: Theme.brass)

            if model.needsLicenseRevalidation || (model.licenseInfo == nil && storedCredentialsExist) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.warning)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tu licencia guardada necesita comprobarse con Polar")
                            .font(.aireBody(11.8, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text("La gracia sin conexión de \(AppConfig.offlineGraceDays) días ha caducado o cambió la fecha del Mac. Pulsa «Revalidar ahora» con conexión a Internet para recuperar la Edición Piloto sin volver a escribir la clave.")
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

            Text("Si ya compraste la Edición Piloto, pega aquí la clave que empieza por AIRE- que recibiste por correo o encontrarás en el Customer Portal de Polar. Se activará en este Mac y se guardará en el Llavero.")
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
                        .help("Borrar clave")
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 36)
                .frame(maxWidth: 360)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Theme.surfaceRaised))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Theme.borderStrong.opacity(0.75), lineWidth: 1))

                AirePrimaryButton(
                    title: "Activar licencia",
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
                    AireSecondaryButton(title: "Revalidar ahora", systemImage: "arrow.clockwise", height: 36, fontSize: 10.5, horizontalPadding: 11) {
                        Task { await model.revalidateLicense() }
                    }
                    .disabled(model.isLicenseBusy)
                }
                Spacer(minLength: 0)
            }

            if let message = model.licenseActionMessage {
                feedback(message, isError: true)
            }

            Text("La validación se realiza contra la API pública de licencias de Polar (api.polar.sh). Sin conexión, la licencia sigue activa durante \(AppConfig.offlineGraceDays) días desde la última comprobación. ¿Problemas con tu clave? Escribe a \(AppConfig.supportEmail).")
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
                Text("Compra protegida · Polar Software, Inc. (Merchant of Record)")
                    .font(.aireBody(11.8, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
            Text("Polar actúa como vendedor legal y Merchant of Record: procesa el pago, calcula los impuestos aplicables, emite el recibo y entrega la clave de licencia. Precio de lanzamiento: \(FreeTierPolicy.priceLabel) en euros, pago único. Reembolso voluntario de 14 días conforme a la política de reembolsos de TarsisTools. Soporte técnico: \(AppConfig.supportEmail).")
                .font(.aireBody(10.8, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(1.7)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                AireSecondaryButton(title: "Términos de venta", systemImage: "doc.text", height: 29, fontSize: 9.6, horizontalPadding: 10) { openWeb("legal/terms.html") }
                AireSecondaryButton(title: "Privacidad", systemImage: "hand.raised", height: 29, fontSize: 9.6, horizontalPadding: 10) { openWeb("legal/privacy.html") }
                AireSecondaryButton(title: "Reembolsos", systemImage: "arrow.uturn.backward", height: 29, fontSize: 9.6, horizontalPadding: 10) { openWeb("legal/refunds.html") }
                AireSecondaryButton(title: "Soporte", systemImage: "envelope", height: 29, fontSize: 9.6, horizontalPadding: 10) {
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

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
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
                AireOverline(text: "TarsisTools · Aeronáutica de memoria", size: 8.2)
                Text("Aire de TarsisTools")
                    .font(.aireDisplay(23, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(AppInfo.versionLine + " · Edición Piloto")
                    .font(.aireBody(10.8, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                Text("Tu Mac, con espacio para respirar.")
                    .font(.aireEditorial(14, weight: .semibold))
                    .foregroundStyle(Theme.oxblood)
                Text("Un monitor y optimizador de memoria para macOS con cabina de aviación de los años veinte. Mira dónde va tu RAM, detecta apps inactivas y libera cachés solo cuando lo necesitas. Plan gratuito generoso y Edición Piloto de pago único.")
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
                AboutFeatureCard(systemImage: "lock.shield.fill", title: "100 % local", text: "Sin cuentas, telemetría ni publicidad. Solo Polar para licencias.", tint: Theme.success, brass: Theme.brass)
                AboutFeatureCard(systemImage: "cpu", title: "Nativo", text: "Swift, SwiftUI y AppKit. Sin Electron ni dependencias externas.", tint: Theme.brass, brass: Theme.brass)
                AboutFeatureCard(systemImage: "bolt.fill", title: "Eficiente", text: "Lee el kernel directamente, sin lanzar top ni ps.", tint: Theme.oxblood, brass: Theme.brass)
            }

            VStack(alignment: .leading, spacing: 11) {
                SettingsCardHeader(systemImage: "keyboard.fill", title: "Atajos de cabina", tint: Theme.brass)
                shortcutRow("Abrir o cerrar Aire de TarsisTools", keys: ["⌥", "⌘", "M"])
                shortcutRow("Abrir Ajustes", keys: ["⌘", ","])
                shortcutRow("Cerrar la ventana activa", keys: ["⌘", "W"])
                shortcutRow("Salir de Aire de TarsisTools", keys: ["⌘", "Q"])
            }
            .cardStyle(padding: 15)

            VStack(alignment: .leading, spacing: 9) {
                SettingsCardHeader(systemImage: "hand.raised.fill", title: "Privacidad y atribución", tint: Theme.brass)
                Text("Aire de TarsisTools es una obra de TarsisTools. No envía datos a ningún servidor, no incluye analítica ni publicidad y no requiere permisos de Accesibilidad. Tus preferencias se guardan solo en tu Mac. La única conexión de red ocurre cuando activas, revalidas o desactivas una licencia contra la API de Polar; las compras las procesa Polar Software, Inc. como Merchant of Record. La limpieza de cachés usa la utilidad purge incluida en macOS y siempre te pide autorización.")
                    .font(.aireBody(11.2, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .lineSpacing(1.8)
                    .fixedSize(horizontal: false, vertical: true)
                Text("© 2026 TarsisTools · Aire de TarsisTools · Soporte: \(AppConfig.supportEmail)")
                    .font(.aireBody(10.2, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
            .cardStyle(padding: 15)

            HStack {
                AireSecondaryButton(
                    title: "Restablecer todos los ajustes",
                    systemImage: "arrow.counterclockwise",
                    tint: Theme.danger,
                    height: 31,
                    fontSize: 10.2,
                    action: { showResetConfirm = true }
                )
                Spacer()
                Text("Hecho para macOS 13 o posterior")
                    .font(.aireBody(10.2, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.horizontal, 2)
        }
        .alert("¿Restablecer los ajustes?", isPresented: $showResetConfirm) {
            Button("Cancelar", role: .cancel) {}
            Button("Restablecer", role: .destructive) { prefs.reset() }
        } message: {
            Text("Se restaurarán los valores predeterminados de Aire de TarsisTools. No se cambian la licencia, el inicio automático ni los permisos de macOS.")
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
