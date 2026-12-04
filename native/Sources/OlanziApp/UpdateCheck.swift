import Foundation
import OSLog

/// 语义化版本比较；只认数字段，无法解析的一律视为“不更新”，避免误报。
enum AppVersion {
    static func components(_ text: String) -> [Int]? {
        let trimmed = text.hasPrefix("v") ? String(text.dropFirst()) : text
        let parts = trimmed.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard !parts.isEmpty, parts.allSatisfy({ $0 != nil }) else { return nil }
        return parts.compactMap { $0 }
    }
    static func isNewer(_ candidate: String, than current: String) -> Bool {
        guard let new = components(candidate), let old = components(current) else { return false }
        for index in 0..<max(new.count, old.count) {
            let a = index < new.count ? new[index] : 0
            let b = index < old.count ? old[index] : 0
            if a != b { return a > b }
        }
        return false
    }
}

struct AppUpdate: Equatable {
    let version: String
    let url: URL
}

/// 读取 GitHub 最新正式版（不含草稿与预发布）；不上传任何本机信息。
enum UpdateCheck {
    static let latestReleaseAPI = URL(string: "https://api.github.com/repos/kccarlos/olanzi/releases/latest")!
    static let interval: TimeInterval = 24 * 60 * 60
    private static let log = Logger(subsystem: "com.github.kccarlos.olanzi-open", category: "update")

    static func parse(_ data: Data) -> AppUpdate? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["draft"] as? Bool != true, object["prerelease"] as? Bool != true,
              let tag = object["tag_name"] as? String, AppVersion.components(tag) != nil,
              let link = object["html_url"] as? String, let url = URL(string: link) else { return nil }
        return AppUpdate(version: tag.hasPrefix("v") ? String(tag.dropFirst()) : tag, url: url)
    }

    @Sendable static func fetchLatest() async throws -> Data {
        var request = URLRequest(url: latestReleaseAPI, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Olanzi-Open-update-check", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            log.info("update check: HTTP \((response as? HTTPURLResponse)?.statusCode ?? -1, privacy: .public)")
            throw URLError(.badServerResponse)
        }
        return data
    }
}
