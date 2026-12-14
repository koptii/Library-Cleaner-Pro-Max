import Foundation
import SwiftUI

struct ScanView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @AppStorage("screenshotAgeDays") private var ageDays = 90
    @State private var mode = ScanMode.exact
    @State private var result: ScanResult?
    @State private var progress = 0
    @State private var total = 0
    @State private var task: Task<Void, Never>?
    @State private var picks: Set<AssetID> = []
    @State private var preview: PreviewSession?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                Picker("Check for", selection: $mode) {
                    ForEach(ScanMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.menu)
                .disabled(task != nil)
                .onChange(of: mode) { result = nil; picks.removeAll() }
                Text(explanation).foregroundStyle(.secondary)
                if mode == .old {
                    Picker("Older than", selection: $ageDays) {
                        ForEach([30, 60, 90, 180, 365], id: \.self) { Text("\($0) days").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: ageDays) { result = nil; picks.removeAll() }
                }
                if task != nil {
                    ProgressView(value: Double(progress), total: Double(max(1,total)))
                    Button("Stop scan · \(progress) / \(total)") { stop() }
                } else if let result {
                    Text("\(result.groups.count) results · \(result.skipped) skipped").font(.headline)
                    Text(mode.requiresKeeper ? "Tap to inspect. Leave one available copy in each group." : "Tap to inspect. Only selected items enter review.").font(.footnote)
                    ForEach(result.groups.indices, id: \.self) { index in
                        groupView(result.groups[index])
                    }
                } else {
                    Button("Scan available items", action: scan).buttonStyle(.borderedProminent)
                    Text("No iCloud downloads during scanning. Unavailable originals are skipped. Large videos can take time.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }.padding()
        }
        .background(.black)
        .navigationTitle("Scan library")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if !picks.isEmpty {
                Button {
                    let safe = (result?.groups ?? []).flatMap { group -> [AssetID] in
                        let open = available(group)
                        guard !mode.requiresKeeper || !open.subtracting(picks).isEmpty else { return [] }
                        return Array(open.intersection(picks))
                    }
                    model.queueTrash(safe)
                    dismiss()
                } label: {
                    Text("Queue for review · \(picks.count)").font(.headline).padding().glassPanel()
                }.padding(.bottom)
            }
        }
        .fullScreenCover(item: $preview) { session in
            AssetPreview(session: session, choice: { _ in PreviewChoice(status: nil, actions: []) },
                         close: { _ in preview = nil })
        }
        .onDisappear { stop() }
    }

    private var explanation: String {
        switch mode {
        case .exact: "Compare local photos and videos by SHA-256. Paired and multi-resource items are skipped. Library metadata can differ."
        case .similar: "Compare consecutive shots taken within five minutes using Apple Vision. Similar shots may capture different moments."
        case .old: "Review screenshots older than your cutoff. Nothing expires automatically."
        case .soft: "Find low-detail thumbnails. Soft light and simple backgrounds can look like blur."
        }
    }

    private func available(_ group: [AssetID]) -> Set<AssetID> {
        Set(group.filter { model.state(of: $0) == .undecided && !model.protected.ids.contains($0) })
    }

    private func groupView(_ group: [AssetID]) -> some View {
        let open = available(group)
        let assets = group.compactMap { model.assetsByID[$0] }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(assets) { item in
                    let id = item.id
                    let marked = picks.contains(id)
                    let allowed = !mode.requiresKeeper ? open.contains(id) :
                        MatchPolicy.canQueue(id, group: group, available: open, selected: picks)
                    VStack(alignment: .leading) {
                        Button { preview = PreviewSession(assets, showing: id) } label: {
                            AssetThumbnail(id: id).frame(width: 154, height: 172)
                                .clipShape(.rect(cornerRadius: 16))
                        }.accessibilityLabel("Preview \(Formatting.day(item.creationDate))")
                        Text(Formatting.day(item.creationDate)).font(.caption).foregroundStyle(.secondary)
                        Button {
                            if marked { picks.remove(id) } else { picks.insert(id) }
                        } label: {
                            Label(marked ? "Undo" : "Select", systemImage: marked ? "checkmark.circle.fill" : "circle")
                        }.disabled(!marked && !allowed)
                    }
                }
            }
        }
    }

    private func stop() { task?.cancel(); task = nil }
    private func scan() {
        progress = 0
        total = 0
        if mode == .old {
            guard let cutoff = Calendar.current.date(byAdding: .day, value: -ageDays, to: Date()) else { return }
            result = ScanResult(groups: MatchPolicy.oldScreenshots(model.screenshots, before: cutoff).map { [$0] })
            return
        }
        task = Task {
            let input = model.assets.filter { model.state(of: $0.id) == .undecided && !model.protected.ids.contains($0.id) }
            let report = await MediaScanner.run(mode, assets: input) { done, count in
                guard !Task.isCancelled else { return }
                progress = done
                total = count
            }
            guard !Task.isCancelled else { return }
            result = report
            task = nil
        }
    }
}
