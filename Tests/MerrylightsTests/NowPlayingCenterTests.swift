import MediaPlayer
import MerryCore
import Testing

@testable import Merrylights

struct NowPlayingCenterTests {
    private func details(isPlaying: Bool, isSounding: Bool) -> [String: Any] {
        NowPlayingCenter.details(
            of: NowPlaying(
                song: .carol(.silentNight), elapsed: 12, duration: 60, isPlaying: isPlaying, isSounding: isSounding))
    }

    @Test func macOSGetsTheSongItsPlaceAndAPicture() throws {
        let details = details(isPlaying: true, isSounding: true)
        #expect(details[MPMediaItemPropertyTitle] as? String == Song.carol(.silentNight).title)
        #expect(details[MPMediaItemPropertyArtist] as? String == Song.carol(.silentNight).origin)
        #expect(details[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? Double == 12)
        #expect(details[MPMediaItemPropertyPlaybackDuration] as? Double == 60)
        let artwork = try #require(details[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork)
        #expect(artwork.image(at: CGSize(width: 64, height: 64)) != nil)
    }

    /// The bar would run ahead of the song otherwise.
    @Test func theProgressBarStandsStillUntilTheSongSounds() {
        func rate(isPlaying: Bool, isSounding: Bool) -> Double? {
            details(isPlaying: isPlaying, isSounding: isSounding)[MPNowPlayingInfoPropertyPlaybackRate] as? Double
        }
        #expect(rate(isPlaying: true, isSounding: true) == 1)
        #expect(rate(isPlaying: true, isSounding: false) == 0)
        #expect(rate(isPlaying: false, isSounding: false) == 0)
    }
}
