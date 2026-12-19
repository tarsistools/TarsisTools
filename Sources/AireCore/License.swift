import Foundation
import Security

// MARK: - Identidad comercial y configuración de TarsisTools

public enum AppConfig {
    public static let brand = "Aire"
    public static let company = "TarsisTools"
    public static let edition = "Pilot Edition"
    public static let version = "1.2"
    public static let supportEmail = "tarsistools@gmail.com"
    public static let companyWebsite = "https://tarsis-tools-web.tarsistools.workers.dev/es"
    public static let website = "https://tarsis-tools-web.tarsistools.workers.dev/aire/"
    /// Página de compra: la web abre el checkout de Polar cuando la organización esté aprobada.
    public static let purchaseURL = website
    public static let checkoutURL = "https://buy.polar.sh/polar_cl_RHzwPDT7k1zEPTKGUMMhQeltez2sDfILl49e72D51vP"

    /// Polar actúa como Merchant of Record (MoR): cobra, emite recibos y entrega las claves.
    public static let polarOrganizationID = "ff1d1fc9-6f83-47bb-a8c6-1d4959c392ae"
    public static let polarProductID = "bde38c16-6ba7-4b50-9bda-1ea44e17ad22"
    public static let polarLicenseBenefitID = "78f87569-7e78-4fc3-9f49-be4153ae227f"

    /// Gracia sin conexión tras la última validación correcta.
    public static let offlineGraceDays = 14
    /// Número máximo de Macs por clave (configurado también en el beneficio de Polar).
    public static let activationLimit = 2
}

/// Reglas del plan gratuito y del pago único. Se mantienen en el núcleo para poder probarlas.
public enum FreeTierPolicy {
    /// Liberaciones rápidas de caché incluidas gratis cada día natural.
    public static let dailyQuickCleanLimit = 3
    public static let priceEUR = 19
    /// Etiqueta de precio localizada (19 € en español, €19 en inglés).
    public static var priceLabel: String { L("€19") }

    public static func remainingQuickCleans(used: Int, isPro: Bool) -> Int {
        guard !isPro else { return Int.max }
        return max(0, dailyQuickCleanLimit - max(0, used))
    }

    public static func canUseQuickClean(used: Int, isPro: Bool) -> Bool {
        isPro || max(0, used) < dailyQuickCleanLimit
    }
}

/// Contador diario persistible: se reinicia al cambiar de día natural.
public struct DailyCounter: Equatable, Sendable {
    public var dayKey: String
    public var count: Int

    public init(dayKey: String = "", count: Int = 0) {
        self.dayKey = dayKey
        self.count = max(0, count)
    }

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Devuelve una versión normalizada para el día de `date`.
    public func normalized(for date: Date, calendar: Calendar = .current) -> DailyCounter {
        let today = Self.dayKey(for: date, calendar: calendar)
        return dayKey == today ? self : DailyCounter(dayKey: today, count: 0)
    }

    public func remaining(limit: Int, for date: Date, calendar: Calendar = .current) -> Int {
        let current = normalized(for: date, calendar: calendar)
        return max(0, limit - current.count)
    }

    /// Consume una unidad si quedan disponibles y devuelve si se permitió.
    public mutating func consume(limit: Int, for date: Date, calendar: Calendar = .current) -> Bool {
        self = normalized(for: date, calendar: calendar)
        guard count < limit else { return false }
        count += 1
        return true
    }
}

// MARK: - Modelos de licencia

public struct LicenseInfo: Codable, Equatable, Sendable {
    public var email: String
    public var status: String
    public var activationID: String
    public var lastValidatedAt: Date

    public init(email: String, status: String, activationID: String, lastValidatedAt: Date) {
        self.email = email
        self.status = status
        self.activationID = activationID
        self.lastValidatedAt = lastValidatedAt
    }

    public var isActive: Bool { status == "granted" }
}

public enum LicenseStatus: Equatable, Sendable {
    case free
    case licensed(LicenseInfo)
}

public enum LicenseError: LocalizedError, Equatable {
    case emptyKey
    case notFound
    case activationLimitReached
    case invalidKey
    case licenseNotActive
    case revoked
    case network
    case server(Int)
    case invalidResponse
    case keychain
    case notActivated

    public var errorDescription: String? {
        switch self {
        case .emptyKey:
            return L("Enter or paste your license key.")
        case .notFound:
            return L("We couldn't find that license key. Check that you copied it completely.")
        case .activationLimitReached:
            return L("This key is already activated on the maximum of 2 Macs. Deactivate it on another Mac or email tarsistools@gmail.com.")
        case .invalidKey:
            return L("The license key is not valid. Check that you copied it completely.")
        case .licenseNotActive:
            return L("The license is not active: it may have been revoked, disabled or expired.")
        case .revoked:
            return L("Your license is no longer valid or this Mac's activation was deactivated. Activate it again or buy a new one.")
        case .network:
            return L("Could not connect to Polar to check the license. Check your Internet connection and try again.")
        case .server(let code):
            return L("Polar responded with an error (%ld). Try again later or email tarsistools@gmail.com.", code)
        case .invalidResponse:
            return L("Polar returned an unexpected response. Try again later.")
        case .keychain:
            return L("Could not save the license to the macOS Keychain.")
        case .notActivated:
            return L("There is no activated license on this Mac.")
        }
    }
}

// MARK: - Llavero de macOS

private struct StoredLicense: Codable, Equatable {
    var key: String
    var activationID: String
}

private enum LicenseKeychain {
    static let service = "com.tarsistools.aire.license"
    static let account = "polar-license"

    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    static func save(_ value: StoredLicense) -> Bool {
        guard let data = try? JSONEncoder().encode(value) else { return false }
        SecItemDelete(baseQuery as CFDictionary)
        var attributes = baseQuery
        attributes[kSecValueData as String] = data
        let status = SecItemAdd(attributes as CFDictionary, nil)
        return status == errSecSuccess
    }

    static func load() -> StoredLicense? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data,
              let value = try? JSONDecoder().decode(StoredLicense.self, from: data),
              !value.key.isEmpty, !value.activationID.isEmpty else { return nil }
        return value
    }

    static func clear() {
        SecItemDelete(baseQuery as CFDictionary)
    }
}

// MARK: - Cliente de Polar License Keys (API pública del Customer Portal)

private enum PolarLicenseClient {
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 30
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.httpCookieStorage = nil
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }()

    static func post(path: String, body: [String: Any]) async throws -> (status: Int, data: Data) {
        guard let url = URL(string: "https://api.polar.sh" + path) else { throw LicenseError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        // Polar filtra firmas de navegador en su API; la app se identifica como cliente HTTP estándar.
        request.setValue("curl/8.7.1", forHTTPHeaderField: "User-Agent")
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw LicenseError.invalidResponse }
            return (http.statusCode, data)
        } catch let error as LicenseError {
            throw error
        } catch {
            throw LicenseError.network
        }
    }
}

private struct ActivationResponse: Decodable {
    struct LicenseKey: Decodable {
        struct Customer: Decodable {
            let email: String?
        }
        let key: String?
        let status: String
        let customer: Customer?
    }
    let id: String
    let licenseKey: LicenseKey

    enum CodingKeys: String, CodingKey {
        case id
        case licenseKey = "license_key"
    }
}

private struct ValidationResponse: Decodable {
    struct Customer: Decodable {
        let email: String?
    }
    struct Activation: Decodable {
        let id: String
    }
    let status: String
    let customer: Customer?
    let activation: Activation?
}

// MARK: - Gestor de licencias de pago único

/// Licencia perpetua de pago único respaldada por Polar License Keys.
///
/// La app activa, valida y desactiva la clave contra la API pública del Customer Portal
/// de Polar (`api.polar.sh`). La clave y el `activation_id` se guardan en el Llavero de
/// macOS. Sin conexión se mantiene una gracia de 14 días desde la última validación.
public enum LicenseManager {
    private static let emailDefaults = "aire.polar.licenseEmail"
    private static let statusDefaults = "aire.polar.licenseStatus"
    private static let lastValidatedDefaults = "aire.polar.lastValidatedAt"

    public static let activationLabel = "Aire on macOS"

    // MARK: Estado persistido

    public static var hasStoredCredentials: Bool {
        LicenseKeychain.load() != nil
    }

    public static var lastValidatedAt: Date? {
        let value = UserDefaults.standard.double(forKey: lastValidatedDefaults)
        return value > 310_000_000 ? Date(timeIntervalSince1970: value) : nil
    }

    private static func storedEmail() -> String? {
        UserDefaults.standard.string(forKey: emailDefaults)
    }

    private static func storedStatus() -> String? {
        UserDefaults.standard.string(forKey: statusDefaults)
    }

    private static func storeMetadata(_ info: LicenseInfo) {
        let defaults = UserDefaults.standard
        defaults.set(info.email, forKey: emailDefaults)
        defaults.set(info.status, forKey: statusDefaults)
        defaults.set(info.lastValidatedAt.timeIntervalSince1970, forKey: lastValidatedDefaults)
    }

    public static func clearLocalLicense() {
        LicenseKeychain.clear()
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: emailDefaults)
        defaults.removeObject(forKey: statusDefaults)
        defaults.removeObject(forKey: lastValidatedDefaults)
    }

    /// Estado local al arrancar (sin red). Devuelve nil si no hay licencia o si la gracia caducó.
    public static func initialStatusInfo(now: Date = Date()) -> LicenseInfo? {
        guard let credentials = LicenseKeychain.load(),
              let last = lastValidatedAt,
              (storedStatus() ?? "granted") == "granted",
              now.timeIntervalSince(last) <= Double(AppConfig.offlineGraceDays) * 86_400.0 else {
            return nil
        }
        return LicenseInfo(
            email: storedEmail() ?? "",
            status: "granted",
            activationID: credentials.activationID,
            lastValidatedAt: last
        )
    }

    /// Hay credenciales guardadas pero necesitan comprobarse con Polar (gracia vencida o sin fecha).
    public static func needsValidation(now: Date = Date()) -> Bool {
        guard LicenseKeychain.load() != nil else { return false }
        guard let last = lastValidatedAt else { return true }
        return now.timeIntervalSince(last) > Double(AppConfig.offlineGraceDays) * 86_400.0
    }

    public static func offlineGraceDaysRemaining(now: Date = Date()) -> Int {
        guard let last = lastValidatedAt else { return 0 }
        return offlineGraceDaysRemaining(since: last, now: now)
    }

    /// Días de gracia restantes a partir de una fecha de validación concreta.
    public static func offlineGraceDaysRemaining(since last: Date, now: Date = Date()) -> Int {
        let remaining = Double(AppConfig.offlineGraceDays) * 86_400.0 - now.timeIntervalSince(last)
        guard remaining > 0 else { return 0 }
        return max(1, Int(ceil(remaining / 86_400.0)))
    }

    // MARK: Activar en este Mac

    @discardableResult
    public static func activate(_ key: String, label: String = activationLabel) async throws -> LicenseInfo {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw LicenseError.emptyKey }

        let result = try await PolarLicenseClient.post(path: "/v1/customer-portal/license-keys/activate", body: [
            "key": trimmed,
            "organization_id": AppConfig.polarOrganizationID,
            "label": label,
        ])
        switch result.status {
        case 200, 201:
            break
        case 403:
            throw LicenseError.activationLimitReached
        case 404:
            throw LicenseError.notFound
        case 422:
            throw LicenseError.invalidKey
        default:
            throw LicenseError.server(result.status)
        }

        let decoded: ActivationResponse
        do {
            decoded = try JSONDecoder().decode(ActivationResponse.self, from: result.data)
        } catch {
            throw LicenseError.invalidResponse
        }
        guard decoded.licenseKey.status == "granted" else { throw LicenseError.licenseNotActive }

        let savedKey = (decoded.licenseKey.key?.isEmpty == false ? decoded.licenseKey.key : nil) ?? trimmed
        let now = Date()
        let info = LicenseInfo(
            email: decoded.licenseKey.customer?.email ?? "",
            status: decoded.licenseKey.status,
            activationID: decoded.id,
            lastValidatedAt: now
        )

        guard LicenseKeychain.save(StoredLicense(key: savedKey, activationID: decoded.id)) else {
            // Si el Llavero falla, liberamos la activación remota para no gastar una de las 2 plazas.
            _ = try? await PolarLicenseClient.post(path: "/v1/customer-portal/license-keys/deactivate", body: [
                "key": savedKey,
                "organization_id": AppConfig.polarOrganizationID,
                "activation_id": decoded.id,
            ])
            throw LicenseError.keychain
        }
        storeMetadata(info)
        return info
    }

    // MARK: Validar licencia guardada

    @discardableResult
    public static func validateStoredLicense() async throws -> LicenseInfo {
        guard let credentials = LicenseKeychain.load() else { throw LicenseError.notActivated }
        let result = try await PolarLicenseClient.post(path: "/v1/customer-portal/license-keys/validate", body: [
            "key": credentials.key,
            "organization_id": AppConfig.polarOrganizationID,
            "activation_id": credentials.activationID,
            "benefit_id": AppConfig.polarLicenseBenefitID,
        ])
        switch result.status {
        case 200:
            break
        case 404:
            clearLocalLicense()
            throw LicenseError.revoked
        case 422:
            throw LicenseError.invalidResponse
        default:
            throw LicenseError.server(result.status)
        }

        let decoded: ValidationResponse
        do {
            decoded = try JSONDecoder().decode(ValidationResponse.self, from: result.data)
        } catch {
            throw LicenseError.invalidResponse
        }
        guard decoded.status == "granted", decoded.activation != nil else {
            clearLocalLicense()
            throw LicenseError.licenseNotActive
        }

        let previousEmail = storedEmail() ?? ""
        let info = LicenseInfo(
            email: decoded.customer?.email ?? previousEmail,
            status: decoded.status,
            activationID: credentials.activationID,
            lastValidatedAt: Date()
        )
        storeMetadata(info)
        return info
    }

    // MARK: Desactivar este Mac

    public static func deactivateStoredLicense() async throws {
        guard let credentials = LicenseKeychain.load() else {
            clearLocalLicense()
            return
        }
        let result = try await PolarLicenseClient.post(path: "/v1/customer-portal/license-keys/deactivate", body: [
            "key": credentials.key,
            "organization_id": AppConfig.polarOrganizationID,
            "activation_id": credentials.activationID,
        ])
        switch result.status {
        case 200, 204, 404:
            // 404: la activación ya no existía en Polar; limpiar en local sigue siendo correcto.
            clearLocalLicense()
        case 422:
            throw LicenseError.invalidResponse
        default:
            throw LicenseError.server(result.status)
        }
    }
}
