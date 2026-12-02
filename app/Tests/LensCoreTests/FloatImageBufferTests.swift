import CoreGraphics
import XCTest
@testable import LensCore

final class FloatImageBufferTests: XCTestCase {
    func testMedianIgnoresInvalidValues() {
        // 3x3，中心周围混入无效值
        let values: [Float] = [
            1, 2, 3,
            0, 5, .nan,
            7, 8, -1,
        ]
        let buffer = FloatImageBuffer(width: 3, height: 3, values: values)
        // 有效值 1,2,3,5,7,8 → 排序后取下标 3 → 5
        XCTAssertEqual(buffer.median(atNormalized: CGPoint(x: 0.5, y: 0.5), radius: 1), 5)
    }

    func testNormalizedCoordinatesUseTopLeftOrigin() {
        let values: [Float] = [
            1, 1,
            9, 9,
        ]
        let buffer = FloatImageBuffer(width: 2, height: 2, values: values)
        XCTAssertEqual(buffer.median(atNormalized: CGPoint(x: 0.1, y: 0.1), radius: 0), 1)
        XCTAssertEqual(buffer.median(atNormalized: CGPoint(x: 0.9, y: 0.9), radius: 0), 9)
    }

    func testAllInvalidReturnsNil() {
        let buffer = FloatImageBuffer(width: 2, height: 1, values: [0, .infinity])
        XCTAssertNil(buffer.median(atNormalized: CGPoint(x: 0.5, y: 0.5), radius: 1))
    }

    func testDepthMapSamplesBuffer() {
        let buffer = FloatImageBuffer(width: 2, height: 2, values: [2, 2, 2, 2])
        let depth = BufferDepthMap(buffer: buffer)
        XCTAssertEqual(depth.depth(atNormalized: CGPoint(x: 0.5, y: 0.5)), 2)
        XCTAssertEqual(depth.image.extent.size, CGSize(width: 2, height: 2))
    }
}
