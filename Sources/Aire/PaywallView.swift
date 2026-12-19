import SwiftUI
import AppKit
import Combine
import AireCore

/// Boleto de la Edición Piloto: se abre al pulsar una función Pro o al agotar la cuota gratuita.
struct PaywallView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences

    let reason: PaywallReason
    let onBuy: () -> Void
    let onEnterKey: () -> Void
    let onClose: () -> Void

    @State private var didScheduleClose = false

    var body: some View {
        ZStack {
            Theme.background
            AviationBackdrop(intensity: 1.15)
            ScrollView {
                VStack(spacing: 12) {
                    topBar
                    posterHeader
                    priceTicket
                    benefitsGrid
                    actionButtons
                    legalFootnote
                }
                .padding(.horizontal, 26)
                .padding(.top, 14)
                .padding(.bottom, 18)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)

            if model.isPro {
                activatedOverlay
            }
        }
        .frame(width: 620, height: 700)
        .background(Theme.background)
        .onReceive(model.$licenseInfo.map { $0 != nil }.removeDuplicates()) { isPro in
            if isPro { scheduleAutoClose() }
        }
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            BrandMark(size: 24)
            VStack(alignment: .leading, spacing: 0) {
                Text("TarsisTools")
                    .font(.aireLabel(12, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                Text(L("Aeronautics of memory"))
                    .font(.aireBody(9.5, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
            Spacer()
            Text(L("TICKET NO. 001 · PILOT CLASS"))
                .font(.aireLabel(8.5, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Theme.brass)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 26, height: 26)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Theme.surface.opacity(0.7)))
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Theme.border, lineWidth: 0.9))
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.cancelAction)
            .help(L("Close (Esc)"))
        }
    }

    private var posterHeader: some View {
        VStack(spacing: 5) {
            AireOverline(text: L("TarsisTools presents · Pilot Edition"), tint: Theme.brass, size: 9)
            BrandMark(size: 50)
                .padding(.top, 2)
            Text("Aire")
                .font(.aireDisplay(25, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(L("PILOT EDITION · ONE-TIME PAYMENT"))
                .font(.aireEngraved(10, weight: .regular))
                .tracking(1.8)
                .foregroundStyle(Theme.oxblood)
            OrnamentRule()
                .frame(width: 300)
                .padding(.vertical, 2)
            Text(reason.headline)
                .font(.aireDisplay(17, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text(reason.message)
                .font(.aireEditorial(13))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 510)
        }
    }

    private var priceTicket: some View {
        HStack(spacing: 0) {
            VStack(spacing: 1) {
                Text(FreeTierPolicy.priceLabel)
                    .font(.aireDisplay(38, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(L("ONE-TIME PAYMENT"))
                    .font(.aireLabel(8.5, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Theme.brass)
            }
            .frame(width: 154)

            TicketPerforation()
                .frame(width: 1)
                .padding(.vertical, 8)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    ProTag(text: L("PILOT EDITION"))
                    Text(L("YOURS FOREVER"))
                        .font(.aireLabel(8.5, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(Theme.brass)
                }
                Text(L("No subscriptions or accounts. Up to %ld Macs with one perpetual key validated by Polar.", AppConfig.activationLimit))
                    .font(.aireBody(11.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(1.6)
                Text(L("Price in euros, taxes included according to your country · Polar, Merchant of Record"))
                    .font(.aireBody(9.8))
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 11)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Theme.surfaceRaised)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Theme.brass.opacity(0.75), lineWidth: 1.1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(Theme.brass.opacity(0.3), lineWidth: 0.6)
                .padding(3.5)
        )
    }

    private var benefitsGrid: some View {
        let columns = [
            GridItem(.flexible(), spacing: 10, alignment: .top),
            GridItem(.flexible(), spacing: 10, alignment: .top),
            GridItem(.flexible(), spacing: 10, alignment: .top)
        ]
        let items: [(String, String, String)] = [
            ("sparkles", L("Free flight"), L("Unlimited releases and guided deep cleanup.")),
            ("bolt.fill", L("Automatic copilot"), L("Threshold cleanup and idle app alerts.")),
            ("chart.line.uptrend.xyaxis", L("Flight log"), L("Trend chart and expanded statistics.")),
            ("paintpalette.fill", L("Cockpit to your taste"), L("4 pigments, Parchment/Night and compact mode.")),
            ("desktopcomputer", L("Two Macs"), L("One AIRE-… key for up to 2 computers.")),
            ("creditcard.fill", L("One-time payment"), L("€19 once. Receipt and key issued by Polar."))
        ]
        return LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
            ForEach(items, id: \.1) { item in
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Image(systemName: item.0)
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(Theme.brass)
                        Text(item.1)
                            .font(.aireLabel(10, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    Text(item.2)
                        .font(.aireBody(10.2, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineSpacing(1.4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(9)
                .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Theme.surface.opacity(0.78))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Theme.border.opacity(0.85), lineWidth: 0.9)
                )
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 7) {
            HStack(spacing: 9) {
                AirePrimaryButton(
                    title: L("Buy license · %@", FreeTierPolicy.priceLabel),
                    systemImage: "ticket.fill",
                    height: 42,
                    fontSize: 12.5,
                    action: onBuy
                )
                .frame(maxWidth: .infinity)

                Button(action: onEnterKey) {
                    HStack(spacing: 6) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 11, weight: .bold))
                        Text(L("I already have a key"))
                            .font(.aireLabel(11, weight: .bold))
                            .textCase(.uppercase)
                            .tracking(0.6)
                    }
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 13)
                    .frame(height: 42)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Theme.surface.opacity(0.65)))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Theme.brass.opacity(0.65), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .fixedSize()
            }

            Button(L("Continue with the free plan")) { onClose() }
                .buttonStyle(.plain)
                .font(.aireBody(11, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
                .underline()
        }
    }

    private var legalFootnote: some View {
        VStack(spacing: 2) {
            Text(L("The purchase is completed on the TarsisTools website with Polar's secure checkout. You'll receive your AIRE-… key by email and can download the app from the confirmation or the Customer Portal."))
                .font(.aireBody(9.8, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .multilineTextAlignment(.center)
                .lineSpacing(1.4)
                .fixedSize(horizontal: false, vertical: true)
            Text(L("Questions? Email us at %@. Voluntary 14-day refund.", AppConfig.supportEmail))
                .font(.aireBody(9.8, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: 520)
    }

    private var activatedOverlay: some View {
        ZStack {
            Theme.background.opacity(0.94).ignoresSafeArea()
            VStack(spacing: 10) {
                BrandMark(size: 64)
                Text(L("Clear skies!"))
                    .font(.aireDisplay(28, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                Text(L("The Pilot Edition is now active on this Mac."))
                    .font(.aireEditorial(15))
                    .foregroundStyle(Theme.textSecondary)
                Text(L("The copilot and flight log are ready."))
                    .font(.aireBody(12, weight: .medium))
                    .foregroundStyle(Theme.brass)
            }
            .padding(30)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.brass.opacity(0.7), lineWidth: 1.2))
        }
    }

    private func scheduleAutoClose() {
        guard !didScheduleClose else { return }
        didScheduleClose = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            onClose()
        }
    }
}

/// Línea de perforación vertical de un boleto.
struct TicketPerforation: View {
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                path.move(to: CGPoint(x: 0.5, y: 0))
                path.addLine(to: CGPoint(x: 0.5, y: geometry.size.height))
            }
            .stroke(Theme.brass.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
        }
    }
}
