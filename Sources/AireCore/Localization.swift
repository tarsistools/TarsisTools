import Foundation

/// Idiomas de la interfaz de Aire. El inglés es el idioma fuente y el que se usa
/// como respaldo cuando el sistema no está en ninguno de los idiomas disponibles.
public enum AppLanguage: String, CaseIterable, Codable, Sendable, Identifiable {
    case system
    case en
    case es
    case it
    case ru
    case fr
    case de
    case zh

    public var id: String { rawValue }

    /// Nombre del idioma en su propia lengua (el caso «system» se localiza con `L`).
    public var nativeName: String {
        switch self {
        case .system: return L("System")
        case .en: return "English"
        case .es: return "Español"
        case .it: return "Italiano"
        case .ru: return "Русский"
        case .fr: return "Français"
        case .de: return "Deutsch"
        case .zh: return "简体中文"
        }
    }

    /// Identificador regional para `Locale` y `String(format:)`.
    public var localeIdentifier: String {
        switch self {
        case .system, .en: return "en"
        case .es: return "es"
        case .it: return "it"
        case .ru: return "ru"
        case .fr: return "fr"
        case .de: return "de"
        case .zh: return "zh_Hans"
        }
    }

    /// Idioma preferido del sistema si está disponible; si no, inglés.
    public static var systemPreferred: AppLanguage {
        for preferred in Locale.preferredLanguages {
            let code = preferred.lowercased()
            if code.hasPrefix("es") { return .es }
            if code.hasPrefix("it") { return .it }
            if code.hasPrefix("ru") { return .ru }
            if code.hasPrefix("fr") { return .fr }
            if code.hasPrefix("de") { return .de }
            if code.hasPrefix("zh") { return .zh }
            if code.hasPrefix("en") { return .en }
        }
        return .en
    }
}

/// Localizador ligero de Aire. Las claves son las cadenas en inglés; los catálogos
/// para cada idioma se generan en `LocalizationCatalog.swift` a partir de `Locales/*.txt`.
public enum L10n {
    /// Idioma seleccionado por el usuario. Por defecto sigue el idioma del sistema.
    public static var language: AppLanguage = .system

    /// Idioma realmente aplicado tras resolver el modo «Sistema».
    public static var resolvedLanguage: AppLanguage {
        switch language {
        case .system: return AppLanguage.systemPreferred
        default: return language
        }
    }

    public static var locale: Locale {
        Locale(identifier: resolvedLanguage.localeIdentifier)
    }

    /// Traduce una clave; si falta la traducción, devuelve la clave en inglés.
    public static func t(_ key: String) -> String {
        let resolved = resolvedLanguage
        guard resolved != .en else { return key }
        if let value = LocalizationCatalog.table(for: resolved)[key] {
            return value
        }
        return key
    }

    /// Formatea una clave traducida con argumentos posicionales o `%@`, `%ld`, `%.0f`…
    public static func t(_ key: String, _ arguments: [CVarArg]) -> String {
        String(format: t(key), locale: locale, arguments: arguments)
    }
}

/// Sonda de solo lectura para las pruebas del catálogo de idiomas.
public enum LocalizationCatalogProbe {
    public static func translationCount(for language: AppLanguage) -> Int {
        if language == .en || language == .system {
            return LocalizationCatalog.englishKeys.count
        }
        return LocalizationCatalog.table(for: language).count
    }
}

/// Atajo para traducir una clave en inglés.
public func L(_ key: String) -> String {
    L10n.t(key)
}

/// Atajo para traducir y formatear una clave con argumentos.
public func L(_ key: String, _ args: CVarArg...) -> String {
    L10n.t(key, args)
}
