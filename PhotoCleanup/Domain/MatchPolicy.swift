import Foundation

nonisolated enum MatchPolicy {
    static func canQueue(_ id: AssetID, group: [AssetID], available: Set<AssetID>, selected: Set<AssetID>) -> Bool {
        group.contains(id) && available.contains(id) &&
        group.contains { $0 != id && available.contains($0) && !selected.contains($0) }
    }

    static func oldScreenshots(_ assets: [AssetInfo], before cutoff: Date) -> [AssetID] {
        assets.compactMap { item in
            guard item.isScreenshot, let date = item.creationDate, date < cutoff else { return nil }
            return item.id
        }
    }

    static func candidates(_ assets: [AssetInfo]) -> [AssetInfo] {
        let media = assets.filter { $0.kind != .other }
        // Equal file contents imply equal dimensions. Only the digest confirms a match.
        let groups = Dictionary(grouping: media) { [$0.pixelWidth, $0.pixelHeight, $0.kind == .video ? 1 : 0] }
        return groups.values.filter { $0.count > 1 }.flatMap { $0 }
    }
}
