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

    @Test func prefilterSeparatesPhotosVideosAndDifferentDimensions() {
        let photos = [AssetInfo(id: a, creationDate: nil), AssetInfo(id: b, creationDate: nil)]
        let video = AssetInfo(id: c, kind: .video, creationDate: nil)
        let small = AssetInfo(id: AssetID("small"), creationDate: nil, pixelWidth: 100)
        #expect(MatchPolicy.candidates(photos + [video, small]) == photos)
    }
}
