import Foundation
import Darwin
import AireCore

// Las pruebas de formato y textos comprueban las traducciones en español.
L10n.language = .es

// Runner de pruebas sin dependencias. Se compila y ejecuta con ./test.sh.

private var passed = 0
private var failed = 0
private var currentGroup = ""

private func group(_ name: String, _ body: () -> Void) {
    currentGroup = name
    print("\n▸ \(name)")
    body()
}

private func check(_ condition: @autoclosure () -> Bool, _ message: String, file: StaticString = #file, line: UInt = #line) {
    if condition() {
        passed += 1
    } else {
        failed += 1
        print("  ✗ [\(currentGroup)] \(message) (línea \(line))")
    }
}

private func checkEqual<T: Equatable>(_ actual: T, _ expected: T, _ message: String, line: UInt = #line) {
    if actual == expected {
        passed += 1
    } else {
        failed += 1
        print("  ✗ [\(currentGroup)] \(message): esperado «\(expected)», obtenido «\(actual)» (línea \(line))")
    }
}

private let GiB: UInt64 = 1024 * 1024 * 1024
private let MiB: UInt64 = 1024 * 1024

/// Construye una foto con un porcentaje de memoria disponible determinado.
private func makeSnapshot(
    total: UInt64 = 16 * GiB,
    availableFraction: Double,
    cachedShareOfAvailable: Double = 0.5,
    kernel: MemoryPressureLevel = .normal,
    swapUsed: UInt64 = 0
) -> MemorySnapshot {
    let available = UInt64(Double(total) * availableFraction)
    let used = total - available
    let app = UInt64(Double(used) * 0.6)
    let wired = UInt64(Double(used) * 0.25)
    let compressed = used - app - wired
    return MemorySnapshot(
        timestamp: Date(timeIntervalSince1970: 1_800_000_000),
        total: total,
        app: app,
        wired: wired,
        compressed: compressed,
        cached: UInt64(Double(available) * cachedShareOfAvailable),
        swapTotal: 2 * GiB,
        swapUsed: swapUsed,
        kernelPressure: kernel
    )
}

// MARK: - Modelo y normalización

group("MemorySnapshot: invariantes y normalización") {
    let snapshot = MemorySnapshot(
        total: 100,
        app: 30,
        wired: 20,
        compressed: 10,
        cached: 15
    )
    checkEqual(snapshot.used, 60, "usado = app + wired + compressed")
    checkEqual(snapshot.available, 40, "disponible = total − usado")
    checkEqual(snapshot.free, 25, "libre = disponible − caché")
    checkEqual(snapshot.used + snapshot.available, snapshot.total, "usado + disponible = total")
    checkEqual(snapshot.cached + snapshot.free, snapshot.available, "caché + libre = disponible")

    let overflow = MemorySnapshot(total: 100, app: 80, wired: 50, compressed: 50, cached: 90)
    checkEqual(overflow.used, 100, "el usado nunca supera el total")
    checkEqual(overflow.available, 0, "el disponible nunca es negativo")
    checkEqual(overflow.cached, 0, "la caché se limita al disponible")
    checkEqual(overflow.free, 0, "no queda libre si todo está usado")

    let zeroTotal = MemorySnapshot(total: 0, app: 0, wired: 0, compressed: 0, cached: 0)
    checkEqual(zeroTotal.total, 1, "el total cero se normaliza a uno")
    check(zeroTotal.usedFraction == 0, "un total normalizado no produce NaN")

    checkEqual(snapshot.usedPercentRounded, 60, "porcentaje usado redondeado")
    checkEqual(snapshot.availablePercentRounded, 40, "porcentaje disponible redondeado")
}

// MARK: - Formato

group("MemoryFormat: español y unidades binarias") {
    checkEqual(MemoryFormat.bytes(24 * GiB), "24 GB", "24 GiB sin decimales")
    checkEqual(MemoryFormat.bytes(UInt64(7.6 * Double(GiB))), "7,6 GB", "7,6 GB con coma decimal")
    checkEqual(MemoryFormat.bytes(512 * MiB), "512 MB", "512 MB")
    checkEqual(MemoryFormat.bytes(0), "0 MB", "cero")
    checkEqual(MemoryFormat.bytes(900), "900 B", "bytes sueltos")
    checkEqual(MemoryFormat.bytes(1536 * MiB), "1,5 GB", "conversión a GB")
    checkEqual(MemoryFormat.percent(0.676), "68 %", "porcentaje redondeado")
    checkEqual(MemoryFormat.percentValue(7.25, decimals: 1), "7,3 %", "porcentaje con decimal")
    checkEqual(MemoryFormat.percent(2.5), "100 %", "porcentaje limitado a 100")
    checkEqual(MemoryFormat.delta(Int64(1.2 * Double(GiB))), "+1,2 GB", "delta positivo")
    checkEqual(MemoryFormat.delta(-Int64(320 * MiB)), "−320 MB", "delta negativo con signo menos tipográfico")
    checkEqual(MemoryFormat.delta(-500), "0 MB", "delta menor a 1 MB")
    checkEqual(MemoryFormat.duration(seconds: 45), "45 s", "duración en segundos")
    checkEqual(MemoryFormat.duration(seconds: 600), "10 min", "duración en minutos")
    checkEqual(MemoryFormat.duration(seconds: 3720), "1 h 2 min", "duración en horas")
    checkEqual(MemoryFormat.inactivity(30), "Inactiva hace unos segundos", "inactividad recién detectada")
    checkEqual(MemoryFormat.inactivity(720), "Inactiva hace 12 min", "inactividad en minutos")
}

// MARK: - Sampler real

group("MemorySampler: lectura real del kernel") {
    let sampler = MemorySampler()
    guard let first = sampler.sample() else {
        check(false, "el sampler devolvió nil")
        return
    }
    let physical = ProcessInfo.processInfo.physicalMemory
    checkEqual(first.total, physical, "el total coincide con la memoria física")
    checkEqual(first.used + first.available, first.total, "invariante usado + disponible")
    checkEqual(first.app + first.wired + first.compressed, first.used, "invariante del desglose usado")
    checkEqual(first.cached + first.free, first.available, "invariante de caché y libre")
    check(first.usedFraction >= 0 && first.usedFraction <= 1, "fracción usada en rango")
    check(first.availableFraction >= 0 && first.availableFraction <= 1, "fracción disponible en rango")
    check(first.wired > 0, "la memoria cableada es mayor que cero")
    check(first.swapUsed <= first.swapTotal + GiB, "el swap usado es coherente")
    check(abs(first.timestamp.timeIntervalSinceNow) < 5, "la marca de tiempo es actual")
    check([MemoryPressureLevel.normal, .warning, .critical].contains(first.kernelPressure), "presión válida")
    if let freePercent = first.systemFreePercent {
        check((0...100).contains(freePercent), "porcentaje libre del kernel en rango")
    }

    var samples: [MemorySnapshot] = [first]
    for _ in 0..<40 {
        if let next = sampler.sample() { samples.append(next) }
    }
    check(samples.count >= 38, "lecturas repetidas sin fallos")
    check(samples.allSatisfy { $0.used + $0.available == $0.total }, "todas las lecturas mantienen la invariante")

    let start = Date()
    for _ in 0..<200 { _ = sampler.sample() }
    let elapsed = Date().timeIntervalSince(start)
    print(String(format: "  · 200 lecturas en %.1f ms (%.2f ms/lectura)", elapsed * 1000, elapsed * 1000 / 200))
    check(elapsed < 2.0, "200 lecturas deberían ser rápidas incluso en un equipo lento")
}

// MARK: - Procesos

group("ProcessFootprintReader: huella física real") {
    let reader = ProcessFootprintReader()
    let ownPID = getpid()
    let ownFootprint = reader.physicalFootprint(of: ownPID) ?? 0
    check(ownFootprint > 0, "la huella del propio proceso es mayor que cero")

    let start = Date()
    let groups = reader.scan()
    let elapsed = Date().timeIntervalSince(start)
    print(String(format: "  · %d grupos de procesos en %.1f ms", groups.count, elapsed * 1000))
    check(groups.count > 3, "se encontraron varios grupos de procesos")
    check(groups.values.contains { $0.footprint > 0 && $0.processCount >= 1 }, "hay grupos con huella y procesos")
    let scannedFootprint = groups.values.map(\.footprint).reduce(0, +)
    check(scannedFootprint >= ownFootprint, "la suma escaneada incluye al propio proceso")
    check(groups.values.allSatisfy { $0.responsiblePID > 0 && $0.processCount > 0 }, "los grupos tienen PID responsable y al menos un proceso")
    check(elapsed < 2.0, "el escaneo completo es rápido")
    check(reader.physicalFootprint(of: -1) == nil, "PID inválido devuelve nil")
}

// MARK: - Presión y barra de menús

group("PressureEvaluator y política de auto-limpieza") {
    let normal = makeSnapshot(availableFraction: 0.50)
    let tight = makeSnapshot(availableFraction: 0.08)
    let critical = makeSnapshot(availableFraction: 0.04)
    let kernelWarning = makeSnapshot(availableFraction: 0.50, kernel: .warning)
    let kernelCritical = makeSnapshot(availableFraction: 0.50, kernel: .critical)

    checkEqual(PressureEvaluator.severity(for: normal, warningAvailablePercent: 10, criticalAvailablePercent: 5), .normal, "50 % disponible es normal")
    checkEqual(PressureEvaluator.severity(for: tight, warningAvailablePercent: 10, criticalAvailablePercent: 5), .warning, "8 % disponible avisa")
    checkEqual(PressureEvaluator.severity(for: critical, warningAvailablePercent: 10, criticalAvailablePercent: 5), .critical, "4 % disponible es crítico")
    checkEqual(PressureEvaluator.severity(for: kernelWarning, warningAvailablePercent: 10, criticalAvailablePercent: 5), .warning, "el kernel puede avisar antes")
    checkEqual(PressureEvaluator.severity(for: kernelCritical, warningAvailablePercent: 10, criticalAvailablePercent: 5), .critical, "el kernel puede marcar crítico")
    checkEqual(PressureEvaluator.severity(for: tight, warningAvailablePercent: 3, criticalAvailablePercent: 5), .normal, "con umbrales 3/5, un 8 % disponible es normal")
    checkEqual(PressureEvaluator.severity(for: critical, warningAvailablePercent: 3, criticalAvailablePercent: 5), .critical, "con umbrales 3/5, un 4 % disponible es crítico")

    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let enabled = AutoRefreshPolicy(enabled: true, availableThresholdPercent: 10, cooldown: 300)
    check(enabled.shouldRefresh(snapshot: tight, now: now, lastAttempt: nil, isBusy: false), "8 % disponible dispara la limpieza automática")
    check(!enabled.shouldRefresh(snapshot: normal, now: now, lastAttempt: nil, isBusy: false), "50 % disponible no la dispara")
    check(!enabled.shouldRefresh(snapshot: tight, now: now, lastAttempt: nil, isBusy: true), "no se dispara si ya hay una limpieza en curso")
    check(!enabled.shouldRefresh(snapshot: tight, now: now, lastAttempt: now.addingTimeInterval(-60), isBusy: false), "respeta el tiempo de espera")
    check(enabled.shouldRefresh(snapshot: tight, now: now, lastAttempt: now.addingTimeInterval(-301), isBusy: false), "vuelve a intentar tras el tiempo de espera")
    check(enabled.shouldRefresh(snapshot: kernelCritical, now: now, lastAttempt: nil, isBusy: false), "la señal crítica del kernel dispara aunque haya caché")
    check(!AutoRefreshPolicy(enabled: false).shouldRefresh(snapshot: critical, now: now, lastAttempt: nil, isBusy: false), "desactivada nunca se dispara")
}

group("MenuBarPresentation") {
    let total: UInt64 = 16 * GiB
    let snapshot = MemorySnapshot(
        timestamp: Date(),
        total: total,
        app: UInt64(4.0 * Double(GiB)),
        wired: UInt64(1.2 * Double(GiB)),
        compressed: UInt64(1.2 * Double(GiB)),
        cached: UInt64(3.2 * Double(GiB))
    )
    // usado = 6,4 GB (40 %), disponible = 9,6 GB (60 %)
    let percent = MenuBarPresentation.make(snapshot: snapshot, display: .percentage, showIcon: true, warningAvailablePercent: 10, criticalAvailablePercent: 5)
    checkEqual(percent.title, "40 %", "modo porcentaje")
    checkEqual(percent.severity, .normal, "severidad normal")
    check(percent.showIcon, "icono visible")

    let used = MenuBarPresentation.make(snapshot: snapshot, display: .used, showIcon: false, warningAvailablePercent: 10, criticalAvailablePercent: 5)
    checkEqual(used.title, "6,4 GB", "modo usado")
    check(!used.showIcon, "icono oculto si el usuario lo pide")

    let available = MenuBarPresentation.make(snapshot: snapshot, display: .available, showIcon: true, warningAvailablePercent: 10, criticalAvailablePercent: 5)
    checkEqual(available.title, "9,6 GB", "modo disponible")

    let iconOnly = MenuBarPresentation.make(snapshot: snapshot, display: .iconOnly, showIcon: false, warningAvailablePercent: 10, criticalAvailablePercent: 5)
    checkEqual(iconOnly.title, "", "modo solo icono")
    check(iconOnly.showIcon, "solo icono siempre muestra el icono")

    let empty = MenuBarPresentation.make(snapshot: nil, display: .percentage, showIcon: true, warningAvailablePercent: 10, criticalAvailablePercent: 5)
    checkEqual(empty.title, "—", "sin lectura muestra guion")
}

// MARK: - Asesor

group("MemoryAdvisor: recomendaciones útiles") {
    let normal = makeSnapshot(availableFraction: 0.55)
    let normalInsight = MemoryAdvisor.insight(
        for: normal,
        severity: PressureEvaluator.severity(for: normal, warningAvailablePercent: 10, criticalAvailablePercent: 5)
    )
    checkEqual(normalInsight.tone, .positive, "memoria holgada es positiva")
    checkEqual(normalInsight.title, "Todo en orden", "título tranquilo")

    let tight = makeSnapshot(availableFraction: 0.08)
    let topApp = AppMemorySummary(name: "Firefox", footprint: 1_500 * MiB, isActive: false, idleSeconds: 1500)
    let warningInsight = MemoryAdvisor.insight(
        for: tight,
        severity: PressureEvaluator.severity(for: tight, warningAvailablePercent: 10, criticalAvailablePercent: 5),
        topApp: topApp
    )
    checkEqual(warningInsight.tone, .warning, "8 % disponible genera aviso")
    check(warningInsight.message.contains("Firefox"), "menciona la app inactiva más pesada")
    check(warningInsight.message.contains("1,5 GB"), "incluye su consumo formateado")

    let critical = makeSnapshot(availableFraction: 0.04, swapUsed: 2 * GiB)
    let criticalInsight = MemoryAdvisor.insight(
        for: critical,
        severity: PressureEvaluator.severity(for: critical, warningAvailablePercent: 10, criticalAvailablePercent: 5)
    )
    checkEqual(criticalInsight.tone, .critical, "4 % disponible es crítico")
    check(criticalInsight.message.contains("swap"), "menciona el swap cuando es relevante")

    let swapOnly = makeSnapshot(availableFraction: 0.50, swapUsed: 2 * GiB)
    let swapInsight = MemoryAdvisor.insight(for: swapOnly, severity: .normal)
    checkEqual(swapInsight.title, "El swap está trabajando", "swap alto sin presión es informativo")

    let bigIdle = makeSnapshot(availableFraction: 0.50)
    let hog = AppMemorySummary(name: "Chrome", footprint: 5 * GiB, isActive: false, idleSeconds: 60)
    let hogInsight = MemoryAdvisor.insight(for: bigIdle, severity: .normal, topApp: hog)
    check(hogInsight.title.contains("Chrome"), "destaca una app inactiva que acapara más del 25 %")
    checkEqual(hogInsight.tone, .neutral, "es un dato, no una alarma")
}

// MARK: - Inactividad

group("InactivityDetector") {
    var detector = InactivityDetector()
    let t0 = Date(timeIntervalSince1970: 1_900_000_000)
    let policy = InactivityPolicy(threshold: 600, minimumFootprint: 200 * MiB, ignoredKeys: ["ignored.app"])

    let observations = [
        AppObservation(key: "chrome", name: "Google Chrome", footprint: 1_200 * MiB, isActive: false),
        AppObservation(key: "music", name: "Música", footprint: 350 * MiB, isActive: false),
        AppObservation(key: "tiny", name: "Notas", footprint: 40 * MiB, isActive: false),
        AppObservation(key: "active", name: "Editor", footprint: 2_000 * MiB, isActive: true),
        AppObservation(key: "ignored.app", name: "Ignorada", footprint: 1_000 * MiB, isActive: false)
    ]

    let first = detector.update(observations: observations, now: t0, policy: policy)
    check(first.isEmpty, "recién detectadas no generan alerta")
    checkEqual(detector.idleSeconds(for: "chrome", now: t0.addingTimeInterval(120)) ?? -1, 120, "la inactividad se cuenta desde la primera observación")

    let before = detector.update(observations: observations, now: t0.addingTimeInterval(599), policy: policy)
    check(before.isEmpty, "un segundo antes del umbral no alerta")

    let due = detector.update(observations: observations, now: t0.addingTimeInterval(600), policy: policy)
    checkEqual(due.map(\.key), ["chrome", "music"], "ordena por consumo y aplica umbral, mínimo e ignoradas")
    check(abs((due.first?.idleSeconds ?? 0) - 600) < 0.01, "inactividad exacta en el umbral")
    check(detector.idleSeconds(for: "active", now: t0.addingTimeInterval(600)) == nil, "una app activa no tiene inactividad")

    detector.markActive(key: "chrome")
    check(detector.idleSeconds(for: "chrome", now: t0.addingTimeInterval(700)) == nil, "markActive limpia la inactividad")

    let reactivated = [
        AppObservation(key: "chrome", name: "Google Chrome", footprint: 1_200 * MiB, isActive: true),
        AppObservation(key: "music", name: "Música", footprint: 350 * MiB, isActive: false),
        AppObservation(key: "tiny", name: "Notas", footprint: 40 * MiB, isActive: false),
        AppObservation(key: "active", name: "Editor", footprint: 2_000 * MiB, isActive: true),
        AppObservation(key: "ignored.app", name: "Ignorada", footprint: 1_000 * MiB, isActive: false)
    ]
    let at701 = detector.update(observations: reactivated, now: t0.addingTimeInterval(701), policy: policy)
    checkEqual(at701.map(\.key), ["music"], "la app reactivada deja de ser candidata")

    let afterReturn = [
        AppObservation(key: "chrome", name: "Google Chrome", footprint: 1_200 * MiB, isActive: false),
        AppObservation(key: "music", name: "Música", footprint: 350 * MiB, isActive: false),
        AppObservation(key: "tiny", name: "Notas", footprint: 40 * MiB, isActive: false),
        AppObservation(key: "active", name: "Editor", footprint: 2_000 * MiB, isActive: true),
        AppObservation(key: "ignored.app", name: "Ignorada", footprint: 1_000 * MiB, isActive: false)
    ]
    _ = detector.update(observations: afterReturn, now: t0.addingTimeInterval(702), policy: policy)
    checkEqual(detector.idleSeconds(for: "chrome", now: t0.addingTimeInterval(800)) ?? -1, 98, "al volver a inactivarse reinicia el contador")

    let gone = detector.update(observations: [afterReturn[1]], now: t0.addingTimeInterval(900), policy: policy)
    checkEqual(gone.map(\.key), ["music"], "las apps cerradas desaparecen")
    check(detector.idleSeconds(for: "chrome", now: t0.addingTimeInterval(900)) == nil, "se limpia el seguimiento de apps cerradas")

    let zeroPolicy = InactivityPolicy(threshold: 0, minimumFootprint: 0)
    var immediate = InactivityDetector()
    let instant = immediate.update(
        observations: [AppObservation(key: "x", name: "X", footprint: 1, isActive: false)],
        now: t0,
        policy: zeroPolicy
    )
    checkEqual(instant.count, 1, "umbral cero alerta de inmediato")
    detector.reset()
    check(detector.idleSince.isEmpty, "reset limpia todo")
}

// MARK: - Selección para limpieza profunda

group("InactiveSelectionPolicy") {
    let apps: [(key: String, name: String, footprint: UInt64, isActive: Bool)] = [
        (key: "a", name: "Grande inactiva", footprint: 1_200 * MiB, isActive: false),
        (key: "b", name: "Activa", footprint: 3_000 * MiB, isActive: true),
        (key: "c", name: "Mediana inactiva", footprint: 600 * MiB, isActive: false),
        (key: "d", name: "Pequeña", footprint: 50 * MiB, isActive: false),
        (key: "e", name: "Ignorada", footprint: 2_000 * MiB, isActive: false),
        (key: "f", name: "Protegida", footprint: 2_500 * MiB, isActive: false)
    ]
    let policy = InactiveSelectionPolicy(minimumFootprint: 150 * MiB, ignoredKeys: ["e"], protectedKeys: ["f"])
    let selection = policy.candidates(from: apps)
    checkEqual(selection.map(\.key), ["a", "c"], "solo inactivas, no ignoradas, no protegidas y sobre el mínimo")
    checkEqual(selection.first?.footprint, 1_200 * MiB, "conserva la huella")
    check(selection.allSatisfy { $0.footprint >= 150 * MiB }, "respeta el mínimo")
}

// MARK: - Freemium y licencia (reglas locales, sin red)

group("Freemium, cuota diaria y configuración de licencia") {
    checkEqual(FreeTierPolicy.dailyQuickCleanLimit, 3, "el plan gratuito incluye 3 liberaciones rápidas al día")
    checkEqual(FreeTierPolicy.priceEUR, 19, "precio de lanzamiento de pago único")
    checkEqual(FreeTierPolicy.priceLabel, "19 €", "etiqueta de precio")
    checkEqual(FreeTierPolicy.remainingQuickCleans(used: 0, isPro: false), 3, "3 disponibles al empezar el día")
    checkEqual(FreeTierPolicy.remainingQuickCleans(used: 2, isPro: false), 1, "queda 1 tras dos usos")
    checkEqual(FreeTierPolicy.remainingQuickCleans(used: 9, isPro: false), 0, "nunca queda una cuota negativa")
    checkEqual(FreeTierPolicy.remainingQuickCleans(used: 99, isPro: true), Int.max, "Pro no tiene límite diario")
    check(FreeTierPolicy.canUseQuickClean(used: 2, isPro: false), "el tercer uso gratuito está permitido")
    check(!FreeTierPolicy.canUseQuickClean(used: 3, isPro: false), "el cuarto uso gratuito se bloquea")
    check(FreeTierPolicy.canUseQuickClean(used: 3, isPro: true), "Pro puede limpiar aunque haya agotado la cuota gratis")

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let day1 = Date(timeIntervalSince1970: 1_800_000_000) // 2027-01-15 08:00 UTC
    let day2 = day1.addingTimeInterval(86_400)

    var counter = DailyCounter()
    checkEqual(counter.remaining(limit: 3, for: day1, calendar: calendar), 3, "contador nuevo: 3 restantes")
    check(counter.consume(limit: 3, for: day1, calendar: calendar), "primer uso gratis")
    check(counter.consume(limit: 3, for: day1, calendar: calendar), "segundo uso gratis")
    checkEqual(counter.count, 2, "contador refleja dos usos")
    checkEqual(counter.remaining(limit: 3, for: day1, calendar: calendar), 1, "queda un uso hoy")
    check(counter.consume(limit: 3, for: day1, calendar: calendar), "tercer uso gratis")
    check(!counter.consume(limit: 3, for: day1, calendar: calendar), "cuarto intento del día rechazado")
    checkEqual(counter.count, 3, "un intento rechazado no incrementa el contador")
    checkEqual(counter.remaining(limit: 3, for: day1, calendar: calendar), 0, "sin usos restantes hoy")

    // El mismo contador, consultado al día siguiente, se comporta como reiniciado.
    checkEqual(counter.remaining(limit: 3, for: day2, calendar: calendar), 3, "la cuota se reinicia al cambiar de día")
    let normalizedNextDay = counter.normalized(for: day2, calendar: calendar)
    check(normalizedNextDay.count == 0 && normalizedNextDay.dayKey != counter.dayKey, "la normalización diaria pone el contador a cero")
    var nextDayCounter = counter
    check(nextDayCounter.consume(limit: 3, for: day2, calendar: calendar), "se puede volver a limpiar al día siguiente")
    checkEqual(nextDayCounter.count, 1, "el contador del nuevo día empieza en uno")

    checkEqual(AppConfig.company, "TarsisTools", "atribución a TarsisTools")
    checkEqual(AppConfig.brand, "Aire", "marca comercial")
    checkEqual(AppConfig.version, "1.1", "versión 1.1")
    checkEqual(AppConfig.polarOrganizationID, "ff1d1fc9-6f83-47bb-a8c6-1d4959c392ae", "organización Polar de TarsisTools")
    checkEqual(AppConfig.polarProductID.count, 36, "el producto Polar de Aire tiene un ID válido")
    checkEqual(AppConfig.polarLicenseBenefitID.count, 36, "el beneficio de licencias tiene un ID válido")
    check(AppConfig.offlineGraceDays == 14, "gracia offline de 14 días")
    check(AppConfig.activationLimit == 2, "hasta 2 Macs por licencia")
    check(LicenseError.activationLimitReached.errorDescription?.contains("2 Macs") == true, "el error de límite explica las 2 Macs")
    check(LicenseError.emptyKey.errorDescription?.contains("clave") == true, "el error de clave vacía es claro")
    check(AppConfig.purchaseURL.hasPrefix("https://"), "la URL de compra usa HTTPS")
    checkEqual(LicenseManager.offlineGraceDaysRemaining(since: day1, now: day1), 14, "gracia offline: 14 días el día de la validación")
    checkEqual(LicenseManager.offlineGraceDaysRemaining(since: day1, now: day1.addingTimeInterval(2 * 86_400 + 60)), 12, "gracia offline: 12 días tras dos días")
    checkEqual(LicenseManager.offlineGraceDaysRemaining(since: day1, now: day1.addingTimeInterval(15 * 86_400)), 0, "gracia offline: caduca a los 14 días")
}


// MARK: - Localización (inglés principal + 6 idiomas)

group("Localización: inglés, español, italiano, ruso, francés, alemán y chino") {
    let languages: [AppLanguage] = [.en, .es, .it, .ru, .fr, .de, .zh]
    let expectedBrand: [AppLanguage: String] = [
        .en: "Free memory", .es: "Liberar memoria", .it: "Libera memoria",
        .ru: "Освободить память", .fr: "Libérer la mémoire",
        .de: "Speicher freigeben", .zh: "释放内存"
    ]
    for language in languages {
        L10n.language = language
        checkEqual(L("Free memory"), expectedBrand[language], "traducción de Free memory en \(language.rawValue)")
        checkEqual(L("€19"), language == .en || language == .zh ? "€19" : "19 €", "precio localizado en \(language.rawValue)")
        check(LocalizationCatalogProbe.translationCount(for: language) > 0, "catálogo presente para \(language.rawValue)")
    }

    L10n.language = .en
    checkEqual(MemoryFormat.bytes(UInt64(7.6 * Double(GiB))), "7.6 GB", "decimal con punto en inglés")
    checkEqual(MemoryFormat.inactivity(720), "Inactive for 12 min", "inactividad en inglés")
    checkEqual(L("%@ of %@ · %ld %% free", "7.6 GB", "16 GB", 52), "7.6 GB of 16 GB · 52 % free", "formato posicional en inglés")
    L10n.language = .zh
    checkEqual(L("%ld percent", 68), "68%", "porcentaje en chino")
    checkEqual(L("Free memory"), "释放内存", "botón principal en chino")
    L10n.language = .ru
    checkEqual(MemoryFormat.duration(seconds: 3720), "1 ч 2 мин", "duración en ruso")
    L10n.language = .fr
    checkEqual(L("Night"), "Nuit", "tema nocturno en francés")
    L10n.language = .de
    checkEqual(L("Settings…"), "Einstellungen…", "ajustes en alemán")
    L10n.language = .it
    checkEqual(L("Flight log"), "Diario di volo", "bitácora en italiano")
    L10n.language = .es
    checkEqual(L("Flight log"), "Bitácora de vuelo", "bitácora en español")
    checkEqual(L("Free memory"), "Liberar memoria", "botón principal en español")
    checkEqual(AppLanguage.systemPreferred.rawValue.isEmpty, false, "el idioma del sistema se resuelve a un idioma soportado")
}

// MARK: - Resultado

print("\n────────────────────────────────────────")
if failed == 0 {
    print("✓ \(passed) comprobaciones superadas")
    exit(0)
} else {
    print("✗ \(failed) fallos de \(passed + failed) comprobaciones")
    exit(1)
}
