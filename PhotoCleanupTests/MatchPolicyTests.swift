import Foundation
import Testing
@testable import PhotoCleanup

struct MatchPolicyTests {
    let a = AssetID("a")
    let b = AssetID("b")
    let c = AssetID("c")

    @Test func oneCopyMustRemainAvailable() {
        #expect(MatchPolicy.canQueue(a, group: [a,b], available: [a,b], selected: []))
        #expect(!MatchPolicy.canQueue(b, group: [a,b], available: [a,b], selected: [a]))
        #expect(!MatchPolicy.canQueue(a, group: [a,b], available: [a], selected: []))
        #expect(!MatchPolicy.canQueue(b, group: [a,b,c], available: [a,c], selected: []))
    }

    @Test func expiryExcludesUndatedRecentAndOrdinaryPhotos() {
        let cutoff = Date(timeIntervalSince1970: 100)
        let old = cutoff.addingTimeInterval(-1)
        let items = [
            AssetInfo(id: a, isScreenshot: true, creationDate: old),
            AssetInfo(id: b, isScreenshot: true, creationDate: cutoff),
            AssetInfo(id: c, isScreenshot: true, creationDate: nil),
            AssetInfo(id: AssetID("ordinary"), creationDate: old)
        ]
        #expect(MatchPolicy.oldScreenshots(items, before: cutoff) == [a])
    }

    @Test func prefilterSeparatesPhotosVideosAndDifferentDimensions() {
        let photos = [AssetInfo(id: a, creationDate: nil), AssetInfo(id: b, creationDate: nil)]
        let video = AssetInfo(id: c, kind: .video, creationDate: nil)
        let small = AssetInfo(id: AssetID("small"), creationDate: nil, pixelWidth: 100)
        #expect(MatchPolicy.candidates(photos + [video, small]) == photos)
    }
}
