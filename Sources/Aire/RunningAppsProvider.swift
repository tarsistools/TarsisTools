import Foundation
import AppKit
import AireCore

/// Una app en ejecución con su huella física real (incluidos procesos ayudantes).
struct MonitoredApp: Identifiable, Equatable {
    /// Clave estable: bundle identifier o `pid:<pid>` si la app no tiene identificador.
    let id: String
    let pid: pid_t
    let name: String
    let bundleIdentifier: String?
    let footprint: UInt64
    let processCount: Int
    let isActive: Bool
    let isHidden: Bool
    let launchDate: Date?
    let bundleURL: URL?
    let icon: NSImage

    static func == (lhs: MonitoredApp, rhs: MonitoredApp) -> Bool {
        lhs.id == rhs.id
            && lhs.pid == rhs.pid
            && lhs.footprint == rhs.footprint
            && lhs.isActive == rhs.isActive
            && lhs.processCount == rhs.processCount
            && lhs.name == rhs.name
    }

    /// Apps del sistema que Aire muestra pero nunca cierra automáticamente.
    var isSystemApp: Bool {
        guard let bundleIdentifier else { return false }
        return AppProtection.systemBundleIDs.contains(bundleIdentifier)
    }
}

/// Identificadores de apps del sistema que se muestran con fines informativos pero
/// quedan excluidas de alertas de inactividad, cierres automáticos y limpieza profunda.
enum AppProtection {
    static let systemBundleIDs: Set<String> = [
        "com.apple.finder",
        "com.apple.dock",
        "com.apple.controlcenter",
        "com.apple.systemuiserver",
        "com.apple.WindowManager",
        "com.apple.backgroundtaskmanagementagent",
        "com.apple.loginwindow",
        "com.apple.Spotlight",
        "com.apple.notificationcenterui",
        "com.apple.TextInputMenuAgent",
        "com.apple.controlstrip",
        "com.apple.talagent",
        "com.apple.ScreenSaver.Engine",
        "com.apple.SecurityAgent"
    ]
}

/// Enumera las apps regulares en ejecución y les asigna la huella física agregada
/// de todos sus procesos responsables. No lanza `top`, `ps` ni ningún subproceso.
@MainActor
final class RunningAppsProvider {
    private let reader = ProcessFootprintReader()
    private let ownPID = getpid()
    private let ownBundleID = Bundle.main.bundleIdentifier ?? "com.tarsistools.aire"
    private let fallbackIcon = NSWorkspace.shared.icon(forFile: "/System/Applications/Utilities/Terminal.app")

    func scan() -> [MonitoredApp] {
        let groups = reader.scan()
        let running = NSWorkspace.shared.runningApplications

        var apps: [MonitoredApp] = []
        apps.reserveCapacity(running.count)

        for app in running where app.activationPolicy == .regular {
            let pid = app.processIdentifier
            guard pid > 0, pid != ownPID else { continue }

            let bundleID = app.bundleIdentifier?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let bundleID, !bundleID.isEmpty {
                if bundleID == ownBundleID || bundleID.hasPrefix("com.tarsistools.aire") { continue }
            }

            let group = groups[pid]
            let footprint: UInt64
            let count: Int
            if let group {
                footprint = group.footprint
                count = group.processCount
            } else {
                footprint = reader.physicalFootprint(of: pid) ?? 0
                count = 1
            }
            guard footprint > 0 else { continue }

            let rawName = app.localizedName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let name: String
            if !rawName.isEmpty {
                name = rawName
            } else if let bundleID, !bundleID.isEmpty {
                name = bundleID
            } else {
                name = L("Process %d", pid)
            }

            let icon = app.icon
                ?? app.bundleURL.map { NSWorkspace.shared.icon(forFile: $0.path) }
                ?? fallbackIcon

            let key = (bundleID?.isEmpty == false ? bundleID! : "pid:\(pid)")
            apps.append(
                MonitoredApp(
                    id: key,
                    pid: pid,
                    name: name,
                    bundleIdentifier: bundleID,
                    footprint: footprint,
                    processCount: count,
                    isActive: app.isActive,
                    isHidden: app.isHidden,
                    launchDate: app.launchDate,
                    bundleURL: app.bundleURL,
                    icon: icon
                )
            )
        }

        // Si hubiera dos instancias del mismo bundle, conservamos la de mayor consumo.
        var unique: [String: MonitoredApp] = [:]
        for app in apps {
            if let existing = unique[app.id], existing.footprint >= app.footprint { continue }
            unique[app.id] = app
        }

        return unique.values.sorted {
            if $0.footprint == $1.footprint { return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            return $0.footprint > $1.footprint
        }
    }
}
