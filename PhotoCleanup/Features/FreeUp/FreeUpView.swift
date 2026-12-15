import SwiftUI

struct FreeUpView: View {
    enum Cutoff: Hashable, CaseIterable {
        case one, three, six, twelve, custom

        var months: Int? {
            switch self {
            case .one: 1
            case .three: 3
            case .six: 6
            case .twelve: 12
            case .custom: nil
            }
        }

        var label: String {
            months.map { "\($0) mo" } ?? "Custom"
        }
    }

    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var cutoff: Cutoff = .three
    @Environment(\.calendar) private var calendar
    @State private var dateMode = FreeUpDateMode.before
    @State private var endDate = Date.now
    @State private var customDate = Calendar.current.date(byAdding: .year, value: -1, to: .now) ?? .now
    @State private var kind: MediaFilter = .all
    @State private var order: AssetOrder = .oldestFirst
    // Frozen when the screen opens or the cutoff, kind or order changes, so tiles stay put while the user taps
    // and while sizes are still being measured.
    // Closing the viewer only drops tiles that became protected.
    @State private var cutoffDate = Date.now
    @State private var candidates: [AssetInfo] = []
    @State private var skippedProtected = 0
    /// Flipped tiles are the ones to keep.
    @State private var tiles = TileToggles(ids: [])
    /// Counts the user's taps; rebuilding the tiles also changes `flipped` but gets no tick.
    @State private var tileTaps = 0
    @State private var preview: PreviewSession?

    var body: some View {
        let deleteCount = tiles.unflippedCount
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    cutoffPicker
                    Picker("Show", selection: $kind) {
                        ForEach(MediaFilter.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("freeUp.kind")
                    summary(count: deleteCount, bytes: model.sizes.total(of: tiles.unflipped))
                    Label(SafetyCopy.backup, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                    if !candidates.isEmpty {
                        Text("Tap a photo to keep it. Tap again to delete it after all. Touch and hold to view it.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        LazyVGrid(columns: AssetGrid.columns, spacing: 3) {
                            ForEach(candidates) { asset in
                                let isKept = tiles.isFlipped(asset.id)
                                AssetGridCell(asset: asset, badge: isKept ? .keep : nil)
                                    .onTapGesture { toggle(asset.id) }
                                    .opensPreview { preview = PreviewSession(candidates, showing: asset.id) }
                                    .accessibilityAddTraits(.isButton)
                                    .accessibilityValue(isKept ? "Keep" : "Delete")
                                    .accessibilityIdentifier("freeUp.tile")
                            }
                        }
                    } else {
                        Text(cutoff == .custom ? "No matching items for these dates." : kind.emptyNote)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .assetPreview($preview, returningTo: proxy, choice: choice(for:))
        }
        .background(Color.black)
        .navigationTitle("Free up space")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                SortMenu(selection: $order, orders: [.oldestFirst, .biggestFirst], label: \.label, id: "freeUp.sort")
            }
        }
        .sensoryFeedback(.selection, trigger: tileTaps)
        .onAppear(perform: freeze)
        .onChange(of: cutoff) { freeze() }
        .onChange(of: customDate) { freeze() }
        .onChange(of: dateMode) {
            if dateMode == .between, endDate < customDate { endDate = customDate }
            freeze()
        }
        .onChange(of: endDate) { freeze() }
        .onChange(of: calendar) { freeze() }
        .onChange(of: kind) { freeze() }
        .onChange(of: order) { freeze() }
        .onChange(of: preview == nil) { _, closed in
            if closed { dropProtected() }
        }
        .safeAreaInset(edge: .bottom) {
            Button(role: .destructive) {
                model.queueFreeUp(trash: tiles.unflipped, keep: tiles.flippedInOrder)
                router.openApply()
            } label: {
                Text(deleteCount == 0 ? "Nothing to delete" : "Delete \(Formatting.items(deleteCount))")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(deleteCount == 0)
            .padding()
            .background(.bar)
            .accessibilityIdentifier("freeUp.delete")
        }
    }

    private func toggle(_ id: AssetID) {
        tileTaps += 1
        if tiles.toggle(id) {
            model.decide(.keep, for: id)
        } else {
            model.clearDecision(for: id)
        }
    }

    private func choice(for asset: AssetInfo) -> PreviewChoice {
        let toggle = { self.toggle(asset.id) }
        return if tiles.isFlipped(asset.id) {
            PreviewChoice(
                status: .init(text: "Keeping", tint: .keepGreen),
                actions: [.init(title: "Delete after all", tint: .red, perform: toggle)]
            )
        } else {
            PreviewChoice(
                status: .init(text: "Will be deleted", tint: .red),
                actions: [.init(title: "Keep", tint: .keepGreen, perform: toggle)]
            )
        }
    }

    /// Rebuilds the candidate list; pending keeps show as kept tiles.
    private func freeze() {
        let dates: Range<Date>
        if let months = cutoff.months {
            cutoffDate = calendar.date(byAdding: .month, value: -months, to: .now) ?? .now
            dates = Date.distantPast..<cutoffDate
        } else {
            dates = dateMode.dates(from: customDate, through: endDate, calendar: calendar)
        }
        let selection = model.freeUpSelection(in: dates, kind: kind, order: order)
        candidates = selection.candidates
        skippedProtected = selection.skippedProtected
        tiles = TileToggles(ids: selection.candidates.map(\.id), flipped: selection.kept)
    }

    /// An album add in the viewer protects a photo; it leaves the grid and counts as skipped.
    /// The other tiles and the user's taps stay as they were, so `freeze()` is not the tool here.
    private func dropProtected() {
        let remaining = candidates.filter { !model.protected.contains($0.id) }
        guard remaining.count < candidates.count else { return }
        skippedProtected += candidates.count - remaining.count
        candidates = remaining
        tiles = TileToggles(ids: remaining.map(\.id), flipped: tiles.flipped)
    }

    private var cutoffPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(cutoff == .custom ? "Custom dates" : "Older than")
                .font(.subheadline.weight(.semibold))
            Picker("Time period", selection: $cutoff) {
                ForEach(Cutoff.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            if cutoff == .custom {
                Picker("Date range", selection: $dateMode) {
                    Text("Before").tag(FreeUpDateMode.before)
                    Text("After").tag(FreeUpDateMode.after)
                    Text("Between").tag(FreeUpDateMode.between)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("freeUp.dateMode")

                if dateMode == .between {
                    DatePicker("From", selection: $customDate, in: ...max(endDate, customDate), displayedComponents: .date)
                    DatePicker("Through", selection: $endDate, in: calendar.startOfDay(for: customDate)...Date.now, displayedComponents: .date)
                    Text("Includes both dates.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    DatePicker("Date", selection: $customDate, in: ...Date.now, displayedComponents: .date)
                    Text("Excludes the selected day.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Before \(Formatting.day(cutoffDate))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func summary(count: Int, bytes: Int64) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 0))
        return layout {
            figure(count.formatted(), "to delete", id: "freeUp.count")
            figure(Formatting.bytes(bytes), model.isMeasuringSizes ? "up to, measuring…" : "up to", id: "freeUp.bytes")
            figure(skippedProtected.formatted(), "protected, skipped", id: "freeUp.skipped")
        }
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func figure(_ value: String, _ caption: String, id: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.bold())
                .monospacedDigit()
                .accessibilityIdentifier(id)
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private extension MediaFilter {
    var emptyNote: String {
        switch self {
        case .all: "Nothing before this date."
        case .photos: "No photos before this date."
        case .videos: "No videos before this date."
        }
    }
}
