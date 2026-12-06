import XCTest
@testable import Meowtown

final class FoldTests: XCTestCase {
    func testAFoldTopToBottomSplitsTheScreen() {
        let fold = FoldInfo.fold(from: [CGRect(x: 421, y: 0, width: 48, height: 626)])
        XCTAssertTrue(fold.isOpen)
        XCTAssertEqual(fold.foldWidth, 48)
        // A region with wide margins still leaves each half most of the screen, centred on the hinge.
        let wide = FoldInfo.fold(from: [CGRect(x: 395, y: 0, width: 100, height: 626)])
        XCTAssertEqual(wide.foldWidth, 72)
        XCTAssertEqual(wide.division?.midX, 445)
    }

    func testNoFoldOrASidewaysFoldKeepsThePhoneLayout() {
        XCTAssertFalse(FoldInfo.fold(from: []).isOpen)
        XCTAssertFalse(FoldInfo.fold(from: [CGRect(x: 0, y: 300, width: 626, height: 48)]).isOpen)
    }
}
