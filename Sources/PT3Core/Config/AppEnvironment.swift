import Foundation

public enum AppRuntimeEnvironment: String, Codable, Equatable, Sendable {
    case development
    case preview
    case test
    case production

    public static func current(processEnvironment: [String: String] = ProcessInfo.processInfo.environment) -> AppRuntimeEnvironment {
        if processEnvironment["XCTestConfigurationFilePath"] != nil { return .test }
        if processEnvironment["PT3_PREVIEW_MODE"] == "1" { return .preview }
        if processEnvironment["PT3_ENV"] == "production" { return .production }
        return .development
    }
}
