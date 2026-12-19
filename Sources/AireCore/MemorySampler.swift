import Foundation
import Darwin

/// Lee la telemetría real de memoria del kernel mediante `host_statistics64` y `sysctl`.
///
/// No lanza procesos auxiliares ni usa APIs privadas. El puerto del host se crea una
/// sola vez y se libera al destruir el sampler.
public final class MemorySampler {
    private let hostPort: mach_port_t
    private let pageSize: UInt64
    private let totalMemory: UInt64

    public init() {
        hostPort = mach_host_self()

        var size: vm_size_t = 0
        if host_page_size(hostPort, &size) == KERN_SUCCESS, size > 0 {
            pageSize = UInt64(size)
        } else {
            let fallback = sysconf(_SC_PAGESIZE)
            pageSize = fallback > 0 ? UInt64(fallback) : 4096
        }

        var memory: UInt64 = ProcessInfo.processInfo.physicalMemory
        var memorySize = MemoryLayout<UInt64>.size
        if sysctlbyname("hw.memsize", &memory, &memorySize, nil, 0) == 0, memory > 0 {
            totalMemory = memory
        } else {
            totalMemory = ProcessInfo.processInfo.physicalMemory
        }
    }

    deinit {
        mach_port_deallocate(mach_task_self_, hostPort)
    }

    /// Realiza una lectura completa y consistente.
    public func sample(now: Date = Date()) -> MemorySnapshot? {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size
        )
        let result: kern_return_t = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                host_statistics64(hostPort, HOST_VM_INFO64, rebound, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }

        let page = Double(pageSize)
        let active = Double(stats.active_count) * page
        let inactive = Double(stats.inactive_count) * page
        let speculative = Double(stats.speculative_count) * page
        let wired = Double(stats.wire_count) * page
        let compressed = Double(stats.compressor_page_count) * page
        let purgeable = Double(stats.purgeable_count) * page
        let external = Double(stats.external_page_count) * page

        // Fórmula equivalente a la de Actividad Monitor / Stats:
        // usado = activas + inactivas + especulativas + cableadas + comprimidas − purgables − externas
        // app   = usado − cableadas − comprimidas
        // caché = purgables + externas
        let total = Double(totalMemory)
        let rawUsed = active + inactive + speculative + wired + compressed - purgeable - external
        let used = max(0, min(total, rawUsed))
        let rawApp = max(0, used - wired - compressed)
        let rawCached = max(0, purgeable + external)

        let pressureRaw = readInt32("kern.memorystatus_vm_pressure_level") ?? 1
        let pressure: MemoryPressureLevel
        switch pressureRaw {
        case 2: pressure = .warning
        case 4: pressure = .critical
        default: pressure = .normal
        }

        let systemFree = readInt32("kern.memorystatus_level").map { Int($0) }
        let swap = readSwap()

        return MemorySnapshot(
            timestamp: now,
            total: UInt64(total),
            app: UInt64(rawApp),
            wired: UInt64(wired),
            compressed: UInt64(compressed),
            cached: UInt64(rawCached),
            swapTotal: swap.total,
            swapUsed: swap.used,
            kernelPressure: pressure,
            kernelPressureRaw: pressureRaw,
            systemFreePercent: systemFree
        )
    }

    private func readInt32(_ name: String) -> Int32? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0, size == MemoryLayout<Int32>.size else {
            return nil
        }
        return value
    }

    private func readSwap() -> (total: UInt64, used: UInt64) {
        var usage = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        guard sysctlbyname("vm.swapusage", &usage, &size, nil, 0) == 0 else {
            return (0, 0)
        }
        return (UInt64(usage.xsu_total), UInt64(usage.xsu_used))
    }
}
