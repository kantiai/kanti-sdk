import Coffee
import XCTest

final class CoffeeTests: XCTestCase {
    func testOneMoreCup() { XCTAssertEqual(cups(3), 4) }
}
