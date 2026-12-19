import Foundation
import Darwin

/// Huella física agregada de un proceso responsable y todos sus ayudantes.
public struct ProcessFootprintGroup: Equatable, Sendable {
    public let responsiblePID: pid_t
    public let footprint: UInt64
    public let processCount: Int

    public init(responsiblePID: pid_t, footprint: UInt64, processCount: Int) {
        self.responsiblePID = responsiblePID
        self.footprint = footprint
        self.processCount = processCount
    }
}

/// Lee la huella física (`phys_footprint`) de todos los procesos con `proc_pid_rusage`.
///
/// Es la misma métrica que usa Actividad Monitor en la columna «Memoria». Al agrupar
/// por proceso responsable, los ayudantes de Chrome o Firefox se suman a su app.
/// Si el símbolo de responsabilidad no estuviera disponible en el sistema, se usa
/// el PID propio de cada proceso como alternativa segura.
public final class ProcessFootprintReader {
    private typealias ResponsiblePIDFunction = @convention(c) (CInt) -> CInt
    private let responsiblePID: ResponsiblePIDFunction?
    private let libSystemHandle: UnsafeMutableRawPointer?

    public init() {
        let handle = dlopen("/usr/lib/libSystem.B.dylib", RTLD_NOW)
        libSystemHandle = handle
        if let handle, let symbol = dlsym(handle, "responsibility_get_pid_responsible_for_pid") {
            responsiblePID = unsafeBitCast(symbol, to: ResponsiblePIDFunction.self)
        } else {
            responsiblePID = nil
        }
    }

    deinit {
        if let libSystemHandle {
            dlclose(libSystemHandle)
        }
    }

    /// Devuelve un diccionario indexado por PID responsable.
    public func scan() -> [pid_t: ProcessFootprintGroup] {
        guard let pids = listAllPIDs(), !pids.isEmpty else { return [:] }

        var groups: [pid_t: ProcessFootprintGroup] = [:]
        groups.reserveCapacity(512)

        for pid in pids where pid > 0 {
            guard let footprint = physicalFootprint(of: pid), footprint > 0 else { continue }
            let rawResponsible = responsiblePID?(pid) ?? pid
            let key = rawResponsible > 0 ? rawResponsible : pid
            if let existing = groups[key] {
                groups[key] = ProcessFootprintGroup(
                    responsiblePID: key,
                    footprint: existing.footprint + footprint,
                    processCount: existing.processCount + 1
                )
            } else {
                groups[key] = ProcessFootprintGroup(
                    responsiblePID: key,
                    footprint: footprint,
                    processCount: 1
                )
            }
        }
        return groups
    }

    /// Huella física de un único proceso.
    public func physicalFootprint(of pid: pid_t) -> UInt64? {
        guard pid > 0 else { return nil }
        var info = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { rebound in
                proc_pid_rusage(pid, RUSAGE_INFO_V4, rebound)
            }
        }
        guard result == 0, info.ri_phys_footprint > 0 else { return nil }
        return info.ri_phys_footprint
    }

    private func listAllPIDs() -> [pid_t]? {
        let neededBytes = proc_listpids(UInt32(PROC_ALL_PIDS), 0, nil, 0)
        guard neededBytes > 0 else { return nil }
        let capacity = Int(neededBytes) / MemoryLayout<pid_t>.size + 64
        var buffer = [pid_t](repeating: 0, count: capacity)
        let written = buffer.withUnsafeMutableBytes { raw -> Int32 in
            proc_listpids(
                UInt32(PROC_ALL_PIDS),
                0,
                raw.baseAddress,
                Int32(raw.count * MemoryLayout<pid_t>.size)
            )
        }
        guard written > 0 else { return nil }
        let count = min(Int(written) / MemoryLayout<pid_t>.size, capacity)
        return Array(buffer.prefix(count))
    }
}
