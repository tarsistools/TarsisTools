import Foundation
import Security
import Darwin
import AireCore

enum PurgeOutcome: Equatable {
    case purged(output: String?)
    case cancelled
    case unavailable(String)
    case failed(String)

    var isPurged: Bool {
        if case .purged = self { return true }
        return false
    }

    var isCancelled: Bool {
        if case .cancelled = self { return true }
        return false
    }
}

/// Ejecuta `/usr/sbin/purge` con privilegios de administrador.
///
/// Estrategia:
/// 1. `Authorization Services` crea una autorización de sesión y ejecuta `purge`
///    como root. Las credenciales quedan en caché unos minutos, así que limpiezas
///    seguidas no vuelven a pedir la contraseña.
/// 2. `AuthorizationExecuteWithPrivileges` está marcada como no disponible en Swift
///    por su antigüedad, pero sigue presente en macOS. Se invoca a través de `dlsym`,
///    igual que hacen otras utilidades del sistema, y se comprueba su resultado.
/// 3. Si esa vía falla, se usa `osascript` con `do shell script … with administrator
///    privileges`, que muestra el mismo diálogo nativo.
///
/// Todo el trabajo ocurre en una cola serial en segundo plano; la interfaz nunca se bloquea.
final class PurgeService: @unchecked Sendable {
    static let shared = PurgeService()

    private typealias PrivilegedExecuteFunction = @convention(c) (
        AuthorizationRef,
        UnsafePointer<CChar>,
        AuthorizationFlags,
        UnsafePointer<UnsafeMutablePointer<CChar>>,
        UnsafeMutablePointer<UnsafeMutablePointer<FILE>?>?
    ) -> OSStatus

    private static let canceledStatus: OSStatus = -60006
    private static let deniedStatus: OSStatus = -60005

    private let queue = DispatchQueue(label: "com.tarsistools.aire.purge", qos: .userInitiated)
    private var authorization: AuthorizationRef?
    private let privilegedExecute: PrivilegedExecuteFunction?

    private init() {
        if let handle = dlopen("/System/Library/Frameworks/Security.framework/Security", RTLD_LAZY),
           let symbol = dlsym(handle, "AuthorizationExecuteWithPrivileges") {
            privilegedExecute = unsafeBitCast(symbol, to: PrivilegedExecuteFunction.self)
        } else {
            privilegedExecute = nil
        }
    }

    func purge() async -> PurgeOutcome {
        await withCheckedContinuation { (continuation: CheckedContinuation<PurgeOutcome, Never>) in
            queue.async {
                continuation.resume(returning: self.runPurge())
            }
        }
    }

    // MARK: - Implementación (cola serial)

    private func purgeExecutablePath() -> String? {
        let candidates = [
            "/usr/sbin/purge",
            "/usr/bin/purge",
            "/Library/Developer/CommandLineTools/usr/bin/purge"
        ]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    private func runPurge() -> PurgeOutcome {
        guard let path = purgeExecutablePath() else {
            return .unavailable(L("The macOS “purge” tool was not found on this system."))
        }

        if geteuid() == 0 {
            return runDirect(path: path)
        }

        guard let privilegedExecute else {
            return runViaOsascript(path: path)
        }

        let authStatus = ensureAuthorization()
        if authStatus == Self.canceledStatus {
            return .cancelled
        }
        guard authStatus == errAuthorizationSuccess, let authorization else {
            return .failed(L("Could not authorize the cleanup (code %d).", authStatus))
        }

        var pipe: UnsafeMutablePointer<FILE>?
        // purge no recibe argumentos: pasamos un puntero a un arreglo terminado en NULL.
        var noArguments: UnsafeMutablePointer<CChar>? = nil
        let execStatus: OSStatus = withUnsafePointer(to: &noArguments) { pointer in
            let arguments = UnsafeRawPointer(pointer)
                .assumingMemoryBound(to: UnsafeMutablePointer<CChar>.self)
            return privilegedExecute(authorization, path, [], arguments, &pipe)
        }

        if execStatus == errAuthorizationSuccess {
            let output = readAndClose(pipe: pipe)
            return interpret(output: output)
        }
        if execStatus == Self.canceledStatus {
            return .cancelled
        }
        if execStatus == Self.deniedStatus {
            return .failed(L("macOS denied authorization to purge the cache."))
        }

        // Si la API antigua no está disponible en este sistema, probamos AppleScript.
        return runViaOsascript(path: path)
    }

    private func ensureAuthorization() -> OSStatus {
        if authorization == nil {
            var reference: AuthorizationRef?
            let status = AuthorizationCreate(nil, nil, [], &reference)
            guard status == errAuthorizationSuccess, let reference else { return status }
            authorization = reference
        }
        guard let authorization else { return OSStatus(-60000) }

        // Primero intentamos reutilizar credenciales en caché sin interacción.
        let quietStatus = copyExecuteRight(to: authorization, flags: [.extendRights])
        if quietStatus == errAuthorizationSuccess { return quietStatus }

        return copyExecuteRight(
            to: authorization,
            flags: [.interactionAllowed, .extendRights, .preAuthorize]
        )
    }

    private func copyExecuteRight(to authorization: AuthorizationRef, flags: AuthorizationFlags) -> OSStatus {
        guard let rightName = strdup(kAuthorizationRightExecute) else {
            return OSStatus(-60000)
        }
        defer { free(rightName) }

        var item = AuthorizationItem(
            name: UnsafePointer(rightName),
            valueLength: 0,
            value: nil,
            flags: 0
        )
        return withUnsafeMutablePointer(to: &item) { itemPointer in
            var rights = AuthorizationRights(count: 1, items: itemPointer)
            return AuthorizationCopyRights(authorization, &rights, nil, flags, nil)
        }
    }

    private func readAndClose(pipe: UnsafeMutablePointer<FILE>?) -> String {
        guard let pipe else { return "" }
        var output = ""
        var buffer = [CChar](repeating: 0, count: 4096)
        while fgets(&buffer, Int32(buffer.count), pipe) != nil {
            output += String(cString: buffer)
        }
        fclose(pipe)
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func interpret(output: String) -> PurgeOutcome {
        if output.isEmpty {
            return .purged(output: nil)
        }
        let lowered = output.lowercased()
        if lowered.contains("unable to purge") || lowered.contains("operation not permitted") || lowered.contains("not permitted") {
            return .failed(L("macOS did not allow purging the system cache."))
        }
        return .purged(output: output)
    }

    // MARK: - Alternativas

    private func runDirect(path: String) -> PurgeOutcome {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe
        do {
            try process.run()
            let outData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            let errData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            let out = String(data: outData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let err = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if process.terminationStatus == 0 {
                return .purged(output: out.isEmpty ? nil : out)
            }
            return .failed(err.isEmpty ? (out.isEmpty ? L("purge exited with code %d.", process.terminationStatus) : out) : err)
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    private func runViaOsascript(path: String) -> PurgeOutcome {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", "do shell script \"\(path)\" with administrator privileges"]
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe
        do {
            try process.run()
            let outData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            let errData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            let out = String(data: outData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let err = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if process.terminationStatus == 0 {
                return interpret(output: out)
            }
            let combined = "\(out) \(err)".lowercased()
            if combined.contains("user canceled") || combined.contains("-128") || combined.contains("cancel") {
                return .cancelled
            }
            let message = !err.isEmpty ? err : (!out.isEmpty ? out : L("Could not run the cleanup."))
            return .failed(message)
        } catch {
            return .failed(error.localizedDescription)
        }
    }
}
