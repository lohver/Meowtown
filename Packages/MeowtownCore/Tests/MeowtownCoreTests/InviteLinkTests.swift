import XCTest
@testable import MeowtownCore

final class InviteLinkTests: XCTestCase {
    func testBrandsAnICloudShareLinkAndDropsItsTitle() {
        let iCloud = URL(string: "https://www.icloud.com/share/0AbC_dEf-123456#Visit_my_cat")!
        XCTAssertEqual(InviteLink.branded(from: iCloud)?.absoluteString, "https://meowtown.app/join#0AbC_dEf-123456")
    }

    func testRoundTrips() {
        let iCloud = URL(string: "https://www.icloud.com/share/0AbCdEf123456")!
        let branded = InviteLink.branded(from: iCloud)!
        XCTAssertEqual(InviteLink.iCloud(from: branded), iCloud)
    }

    func testRejectsOtherLinks() {
        XCTAssertNil(InviteLink.branded(from: URL(string: "https://example.com/share/0AbCdEf123456")!))
        XCTAssertNil(InviteLink.branded(from: URL(string: "https://www.icloud.com/photos/0AbCdEf123456")!))
        XCTAssertNil(InviteLink.iCloud(from: URL(string: "https://meowtown.app/join")!), "no code")
        XCTAssertNil(InviteLink.iCloud(from: URL(string: "https://meowtown.app/join#<script>")!))
        XCTAssertNil(InviteLink.iCloud(from: URL(string: "https://evil.example/join#0AbCdEf123456")!))
    }
}
