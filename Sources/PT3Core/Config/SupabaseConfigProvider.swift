import Foundation

public struct SupabaseConfigProvider: Sendable {
    public var bundleInfo: [String: String]
    public var processEnvironment: [String: String]

    public init(
        bundleInfo: [String: Any] = Bundle.main.infoDictionary ?? [:],
        processEnvironment: [String: String] = ProcessInfo.processInfo.environment
    ) {
        self.bundleInfo = bundleInfo.compactMapValues { $0 as? String }
        self.processEnvironment = processEnvironment
    }

    public func configuration() -> SupabaseClientConfiguration {
        let rawURL = string(for: "SUPABASE_URL")
        let rawKey = string(for: "SUPABASE_PUBLISHABLE_KEY") ?? string(for: "SUPABASE_ANON_KEY")
        let enabled = parseBoolean(for: "SUPABASE_ENABLE_SYNC") == .enabled
        return SupabaseClientConfiguration(
            url: rawURL.flatMap(URL.init(string:)),
            publishableKey: rawKey,
            syncEnabled: enabled
        )
    }

    public func safeDiagnosticMessage() -> String {
        configuration().isConfigured ? "Supabase config present." : "Supabase config missing; sync disabled."
    }

    public func safeSyncEnablementDiagnosticMessage() -> String {
        switch parseBoolean(for: "SUPABASE_ENABLE_SYNC") {
        case .enabled:
            return "SUPABASE_ENABLE_SYNC parsed as enabled"
        case .missing, .disabled:
            return "SUPABASE_ENABLE_SYNC missing or disabled"
        case .invalid:
            return "SUPABASE_ENABLE_SYNC invalid boolean"
        }
    }

    private func string(for key: String) -> String? {
        if let env = processEnvironment[key] {
            return normalizedConfigValue(env)
        }
        if let value = bundleInfo[key] {
            return normalizedConfigValue(value)
        }
        return nil
    }

    private func parseBoolean(for key: String) -> BooleanParseResult {
        guard let raw = string(for: key) else { return .missing }
        switch raw.lowercased() {
        case "true":
            return .enabled
        case "false":
            return .disabled
        default:
            return .invalid
        }
    }

    private func normalizedConfigValue(_ value: String) -> String? {
        var trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count >= 2,
           let first = trimmed.first,
           let last = trimmed.last,
           (first == "\"" && last == "\"") || (first == "'" && last == "'") {
            trimmed.removeFirst()
            trimmed.removeLast()
            trimmed = trimmed.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return trimmed.isEmpty ? nil : trimmed
    }
}

private enum BooleanParseResult {
    case enabled
    case disabled
    case missing
    case invalid
}
