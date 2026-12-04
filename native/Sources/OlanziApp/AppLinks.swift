import Foundation

/// 外部链接集中在这里；仓库是 Olanzi Open 分支，不是上游。
enum AppLinks {
    static let repository = URL(string: "https://github.com/kccarlos/olanzi")!

    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    }
    static var appBuild: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "dev"
    }

    /// 新建 issue 页，正文预填版本与系统，不含任何设备标识。
    static func reportIssueURL(appVersion: String = appVersion, build: String = appBuild,
                               system: String = "macOS " + ProcessInfo.processInfo.operatingSystemVersionString) -> URL {
        var components = URLComponents(url: repository.appendingPathComponent("issues/new"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "body", value: """
            **What happened**


            **Steps to reproduce**


            **Diagnostics** (Settings → Copy Diagnostics, then paste here)


            ---
            Olanzi Open \(appVersion) (\(build)) · \(system)
            """)]
        return components.url!
    }
}
