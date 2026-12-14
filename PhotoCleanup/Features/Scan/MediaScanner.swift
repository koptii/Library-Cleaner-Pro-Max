import Foundation
import CoreGraphics
import CryptoKit
import Photos
import Synchronization
import UIKit
import Vision

nonisolated enum ScanMode: String, CaseIterable, Sendable {
    case exact = "Duplicates"
    case similar = "Similar"
    case soft = "Low detail"
    case old = "Old screenshots"

    var requiresKeeper: Bool { self == .exact || self == .similar }
}

nonisolated struct ScanResult: Sendable {
    var groups: [[AssetID]] = []
    var skipped = 0
}

// PhotoKit delivers data and completion through separate escaping callbacks.
nonisolated private final class ResourceDigest: Sendable {
    private let state = Mutex((hash: SHA256(), hasBytes: false))

    func append(_ chunk: Data) {
        guard !chunk.isEmpty else { return }
        state.withLock {
            $0.hash.update(data: chunk)
            $0.hasBytes = true
        }
    }

    func finish() -> SHA256.Digest? {
        state.withLock { $0.hasBytes ? $0.hash.finalize() : nil }
    }
}

nonisolated private final class ThumbnailBox: Sendable {
    let image = Mutex<CGImage?>(nil)
}

nonisolated enum MediaScanner {
    // Limit memory to a stream of bytes. Exclude edited, paired and multi-resource assets.
    private static func digest(_ asset: PHAsset) async -> SHA256.Digest? {
        let resources = PHAssetResource.assetResources(for: asset)
        guard resources.count == 1, let file = resources.first,
              file.type == .photo || file.type == .video else { return nil }
        let hash = ResourceDigest()
        let options = PHAssetResourceRequestOptions()
        options.isNetworkAccessAllowed = false
        return await withCheckedContinuation { continuation in
            PHAssetResourceManager.default().requestData(for: file, options: options) { chunk in
                hash.append(chunk)
            } completionHandler: { error in
                let value = hash.finish()
                continuation.resume(returning: error == nil ? value : nil)
            }
        }
    }

    private static func thumbnail(_ asset: PHAsset) -> CGImage? {
        let options = PHImageRequestOptions()
        options.isSynchronous = true
        options.isNetworkAccessAllowed = false
        options.deliveryMode = .fastFormat
        let box = ThumbnailBox()
        PHImageManager.default().requestImage(for: asset, targetSize: CGSize(width: 384, height: 384),
            contentMode: .aspectFit, options: options) { image, _ in
            box.image.withLock { $0 = image?.cgImage }
        }
        return box.image.withLock { $0 }
    }

    // Heuristic only. Low contrast, mist and intentionally soft images also score low.
    private static func lowDetail(_ image: CGImage) -> Bool {
        let n = 160
        var pixels = [UInt8](repeating: 0, count: n * n)
        let drawn = pixels.withUnsafeMutableBytes { raw -> Bool in
            guard let context = CGContext(data: raw.baseAddress, width: n, height: n,
                bitsPerComponent: 8, bytesPerRow: n, space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: CGFloat(n), height: CGFloat(n)))
            return true
        }
        guard drawn else { return false }
        var edges = 0
        for i in n..<(n*n) where i % n != 0 {
            edges += abs(Int(pixels[i]) - Int(pixels[i-1])) + abs(Int(pixels[i]) - Int(pixels[i-n]))
        }
        return edges < 6 * (n-1) * (n-1)
    }

    @concurrent static func run(_ mode: ScanMode, assets: [AssetInfo],
        progress: @MainActor @Sendable (Int, Int) -> Void) async -> ScanResult {
        let input = mode == .exact ? MatchPolicy.candidates(assets) : assets.filter { $0.kind == .photo }
        var output = ScanResult()
        var hashes: [SHA256.Digest: [AssetID]] = [:]
        var anchor: (VNFeaturePrintObservation, AssetID, Date)?
        var active: [AssetID] = []
        for (index, item) in input.enumerated() {
            if Task.isCancelled { return ScanResult() }
            if index % 8 == 0 || mode == .exact { await progress(index, input.count) }
            guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [item.id.rawValue], options: nil).firstObject,
                  !asset.isHidden else { output.skipped += 1; continue }
            if mode == .exact {
                if let key = await digest(asset) { hashes[key, default: []].append(item.id) }
                else { output.skipped += 1 }
                continue
            }
            autoreleasepool {
                guard let image = thumbnail(asset) else { output.skipped += 1; return }
                if mode == .soft {
                    if lowDetail(image) { output.groups.append([item.id]) }
                    return
                }
                let request = VNGenerateImageFeaturePrintRequest()
                request.revision = VNGenerateImageFeaturePrintRequestRevision2
                do {
                    try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
                    guard let print = request.results?.first as? VNFeaturePrintObservation,
                          let date = item.creationDate else { output.skipped += 1; return }
                    if let (prior, id, firstDate) = anchor, abs(date.timeIntervalSince(firstDate)) <= 300 {
                        var distance: Float = 0
                        try prior.computeDistance(&distance, to: print)
                        if distance < 0.45 {
                            if active.isEmpty { active.append(id) }
                            active.append(item.id)
                            return
                        }
                    }
                    if !active.isEmpty { output.groups.append(active); active = [] }
                    anchor = (print, item.id, date)
                } catch { output.skipped += 1 }
            }
        }
        if !active.isEmpty { output.groups.append(active) }
        output.groups += hashes.values.filter { $0.count > 1 }
        return output
    }
}
