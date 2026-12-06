import XCTest
import SwiftUI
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

final class FoldColumnTests: XCTestCase {
    func testColumnsMeetTheFoldWhereverItIs() {
        // The system bar takes the right edge, so the fold isn't in the middle of the space.
        let division = CGRect(x: 421, y: 0, width: 48, height: 626)
        let widths = FoldColumns<EmptyView, EmptyView>.widths(frame: CGRect(x: 16, y: 0, width: 765, height: 300), division: division)
        XCTAssertEqual(widths?.0, 405)
        XCTAssertEqual(widths?.1, 312)
    }

    func testSeatedDuoHasACrease() {
        let info = FoldInfo.fold(from: [CGRect(x: 0, y: 440, width: 626, height: 20)], active: [CGRect(x: 0, y: 440, width: 626, height: 20)])
        XCTAssertFalse(info.isOpen)
        XCTAssertTrue(info.isSeated)
        XCTAssertEqual(info.crease?.height, 48)
    }

    func testBookIsOpenAndHalfOpen() {
        let fold = CGRect(x: 421, y: 0, width: 48, height: 626)
        XCTAssertTrue(FoldInfo.fold(from: [fold], active: [fold]).isBook)
        XCTAssertFalse(FoldInfo.fold(from: [fold], active: []).isBook)
    }
}
