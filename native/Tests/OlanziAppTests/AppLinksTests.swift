import XCTest
@testable import OlanziApp

/// “报告问题”链接指向本分支仓库的新建 issue 页，并预填版本，方便排查。
final class AppLinksTests: XCTestCase {
    func testIssueURLOpensNewIssueOnForkWithVersionInfo() throws {
        let url = AppLinks.reportIssueURL(appVersion: "0.1.1", build: "7", system: "macOS 27.2")
        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(components.scheme, "https")
        XCTAssertEqual(components.host, "github.com")
        XCTAssertEqual(components.path, "/kccarlos/olanzi/issues/new")
        let body = try XCTUnwrap(components.queryItems?.first { $0.name == "body" }?.value)
        XCTAssertTrue(body.contains("Olanzi Open 0.1.1 (7)"))
        XCTAssertTrue(body.contains("macOS 27.2"))
    }
}
