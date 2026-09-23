import AppKit
import XCTest
@testable import MediaRemoteAdapter

final class ArtworkPreservationTests: XCTestCase {
    private func track(
        title: String = "Same title", bundle: String? = "com.apple.Music",
        app: String? = "Music", pid: pid_t? = nil,
        contentID: String? = "song-id", albumID: String? = "album-id",
        hasArt: Bool = false
    ) -> TrackInfo {
        TrackInfo(payload: .init(
            title: title, artist: "Same artist", album: "Same album",
            isPlaying: !hasArt, elapsedTimeMicros: hasArt ? 10 : 20,
            applicationName: app, bundleIdentifier: bundle,
            artworkDataBase64: hasArt ? "fixture-artwork" : nil,
            artworkMimeType: hasArt ? "image/png" : nil,
            PID: pid, contentItemIdentifier: contentID,
            albumiTunesStoreAdamIdentifier: albumID,
            artwork: hasArt ? NSImage(size: NSSize(width: 2, height: 2)) : nil))
    }

    private func merge(_ incoming: TrackInfo, _ previous: TrackInfo) -> TrackInfo.Payload {
        MediaController.preservingArtworkIfDowngrade(incoming, previous: previous).payload
    }

    func testSameTrackKeepsArtAndIdentifiersWithFreshPlaybackState() {
        let previous = track(hasArt: true)
        let incoming = track()
        let result = merge(incoming, previous)
        XCTAssertEqual(result.artworkDataBase64, previous.payload.artworkDataBase64)
        XCTAssertTrue(result.artwork === previous.payload.artwork)
        XCTAssertEqual(result.contentItemIdentifier, "song-id")
        XCTAssertEqual(result.albumiTunesStoreAdamIdentifier, "album-id")
        XCTAssertEqual(result.elapsedTimeMicros, 20)
        XCTAssertEqual(result.isPlaying, true)
    }

    func testMissingIdentifiersOnSameTrackKeepPreviousIdentifiers() {
        let result = merge(track(contentID: nil, albumID: nil), track(hasArt: true))
        XCTAssertEqual(result.contentItemIdentifier, "song-id")
        XCTAssertEqual(result.albumiTunesStoreAdamIdentifier, "album-id")
        XCTAssertNotNil(result.artwork)
    }

    func testDifferentAppsCannotInheritArtWithMatchingMetadata() {
        let result = merge(track(bundle: "com.google.Chrome", app: "Chrome"), track(hasArt: true))
        XCTAssertNil(result.artwork)
        XCTAssertNil(result.artworkDataBase64)
    }

    func testIncompleteSourceIdentityCannotInheritArt() {
        XCTAssertNil(merge(track(bundle: nil, app: nil), track(hasArt: true)).artwork)
        XCTAssertNil(merge(track(bundle: nil, app: nil), track(bundle: nil, app: nil, hasArt: true)).artwork)
    }

    func testSourceFallbackRequiresMatchingProcessOrApplication() {
        XCTAssertNotNil(merge(track(bundle: nil, pid: 42), track(bundle: nil, pid: 42, hasArt: true)).artwork)
        XCTAssertNil(merge(track(bundle: nil, pid: 43), track(bundle: nil, pid: 42, hasArt: true)).artwork)
        XCTAssertNotNil(merge(track(bundle: nil), track(bundle: nil, hasArt: true)).artwork)
        XCTAssertNil(merge(track(bundle: nil, app: "Chrome"), track(bundle: nil, hasArt: true)).artwork)
    }

    func testChangedTrackOrKnownIdentifiersCannotInheritArt() {
        let previous = track(hasArt: true)
        XCTAssertNil(merge(track(title: "New title"), previous).artwork)
        XCTAssertNil(merge(track(contentID: "another-song"), previous).artwork)
        XCTAssertNil(merge(track(albumID: "another-album"), previous).artwork)
    }

    func testNoPreviousTrackReturnsIncomingUnchanged() {
        let incoming = track(hasArt: true)
        let result = MediaController.preservingArtworkIfDowngrade(incoming, previous: nil).payload
        XCTAssertTrue(result.artwork === incoming.payload.artwork)
        XCTAssertEqual(result.contentItemIdentifier, incoming.payload.contentItemIdentifier)
    }
}
