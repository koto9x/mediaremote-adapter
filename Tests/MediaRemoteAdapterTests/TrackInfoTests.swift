import AppKit
import XCTest
@testable import MediaRemoteAdapter

final class TrackInfoTests: XCTestCase {
    private func decode(contentID: Any?, albumID: Any?) throws -> TrackInfo.Payload {
        let bitmap = try XCTUnwrap(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 2, pixelsHigh: 2,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
            isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.bitmapData?.initialize(repeating: 0, count: bitmap.bytesPerRow * bitmap.pixelsHigh)
        let image = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        var payload: [String: Any] = [
            "title": "Fixture song", "artist": "Fixture artist", "album": "Fixture album",
            "bundleIdentifier": "com.apple.Music", "isPlaying": true,
            "artworkDataBase64": image.base64EncodedString(), "artworkMimeType": "image/png"
        ]
        payload["contentItemIdentifier"] = contentID
        payload["albumiTunesStoreAdamIdentifier"] = albumID
        let data = try JSONSerialization.data(withJSONObject: ["payload": payload])
        let result = try JSONDecoder().decode(TrackInfo.self, from: data).payload
        XCTAssertEqual(result.title, "Fixture song")
        XCTAssertEqual(result.artist, "Fixture artist")
        XCTAssertEqual(result.isPlaying, true)
        XCTAssertNotNil(result.artwork)
        XCTAssertEqual(result.artwork?.size.width, 2)
        return result
    }

    func testNumericIdentifiersDoNotDiscardArtwork() throws {
        let payload = try decode(contentID: 1880080254, albumID: 1880080253)
        XCTAssertEqual(payload.contentItemIdentifier, "1880080254")
        XCTAssertEqual(payload.albumiTunesStoreAdamIdentifier, "1880080253")
    }

    func testStringIdentifiersRemainOpaque() throws {
        let payload = try decode(contentID: "56414::56432", albumID: "1880080253")
        XCTAssertEqual(payload.contentItemIdentifier, "56414::56432")
        XCTAssertEqual(payload.albumiTunesStoreAdamIdentifier, "1880080253")
    }

    func testNullAndAbsentIdentifiersKeepArtwork() throws {
        for value: Any? in [nil, NSNull()] {
            let payload = try decode(contentID: value, albumID: value)
            XCTAssertNil(payload.contentItemIdentifier)
            XCTAssertNil(payload.albumiTunesStoreAdamIdentifier)
        }
    }

    func testMalformedOptionalIdentifiersDoNotDiscardArtwork() throws {
        for value: Any in [true, 1.25, ["unexpected": "object"], [1, 2]] {
            let payload = try decode(contentID: value, albumID: value)
            XCTAssertNil(payload.contentItemIdentifier)
            XCTAssertNil(payload.albumiTunesStoreAdamIdentifier)
        }
    }
}
