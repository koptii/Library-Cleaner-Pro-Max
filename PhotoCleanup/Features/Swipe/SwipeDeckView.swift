import SwiftUI

struct SwipeDeckView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var deck: SwipeDeck?
    @State private var loadedRevision: Int?
    @State private var order: AssetOrder?
    @State private var open: [AssetID] = []
    /// Created with the deck and gone when it closes, so Undo never reaches decisions made elsewhere.
    @State private var history = DeckHistory()
    @State private var lastDecision: Decision = .keep
    @State private var keptTick = 0
    @State private var trashedTick = 0
    @State private var preview: PreviewSession?
    @State private var albumTarget: AssetID?

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 12) {
            Picker("Show", selection: $model.swipeFilter) {
                ForEach(MediaFilter.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("deck.kind")
            .onChange(of: model.swipeFilter) { refilter() }
            header(remaining: open.count)
            ZStack {
                if open.isEmpty, deck != nil {
                    finished
                }
                ForEach(Array(open.prefix(3).enumerated().reversed()), id: \.element) { depth, id in
                    if let asset = model.assetsByID[id] {
                        SwipeCard(
                            asset: asset,
                            bytes: model.sizes[id],
                            isTop: depth == 0,
                            onDecide: { decide($0, for: id, animated: false) },
                            onTap: { preview = PreviewSession([asset], showing: id) },
                            onZoomOut: asset.creationDate == nil ? nil : { openAround(id) }
                        )
                        .scaleEffect(1 - CGFloat(depth) * 0.04)
                        .offset(y: CGFloat(depth) * 14)
                        .zIndex(Double(-depth))
                        .transition(reduceMotion ? .opacity : .asymmetric(
                            insertion: .scale(scale: 0.9).combined(with: .opacity),
                            removal: .offset(x: lastDecision == .keep ? 600 : -600).combined(with: .opacity)
                        ))
                    }
                }
            }
            .frame(maxHeight: .infinity)
            .animation(.spring(duration: 0.3), value: open.first)
            controls(hasCard: !open.isEmpty)
        }
        .padding()
        .background(Color.black)
        .navigationTitle("Timeline")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("More options", systemImage: "ellipsis.circle") {
                    router.path.append(.library)
                }
                .accessibilityIdentifier("deck.options")
            }
            ToolbarItem(placement: .topBarTrailing) {
                // Sorts on the menu pick, not when deal() sets `order`; the closure form avoids a swift-frontend 6.3.1 crash.
                SortMenu(selection: Binding(get: { order }, set: { sort($0) }), orders: orders, label: { $0?.label ?? "Shuffled" }, id: "deck.sort")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { router.openApply() }
                    .bold()
                    .disabled(model.pendingSummary.isEmpty)
                    .accessibilityIdentifier("deck.done")
            }
        }
        .sensoryFeedback(.success, trigger: keptTick)
        .sensoryFeedback(.impact(weight: .heavy), trigger: trashedTick)
        .assetPreview($preview, choice: choice(for:))
        .sheet(item: $albumTarget, onDismiss: refilter) { AlbumPicker(assetIDs: [$0]) }
        .onAppear(perform: refilter)
        // The card under the album picker stays until the picker closes.
        .onChange(of: model.revision) { if albumTarget == nil { refilter() } }
    }

    private let orders: [AssetOrder?] = [.newestFirst, .oldestFirst, .biggestFirst, nil]

    /// Rebuilds the open cards from the deck dealt when it opened.
    private func refilter() {
        if loadedRevision != model.libraryRevision {
            deal()
            loadedRevision = model.libraryRevision
        }
        let available = deck?.open(pending: model.pending, protected: model.protected, assetsByID: model.assetsByID) ?? []
        open = Buckets.matching(available, model.swipeFilter, assetsByID: model.assetsByID)
    }

    private func deal() {
        order = model.timelineOrder
        // Keep all IDs in the root timeline so clearing a decision or protection restores its card.
        var dealt = SwipeDeck(dealing: model.assets.map(\.id), filter: .all,
                              assetsByID: model.assetsByID, pending: PendingDecisions(), protected: ProtectedSet())
        // PhotoKit already supplies newest-first order, including a stable order for ties.
        if order == nil {
            dealt.shuffle()
        } else if order != .newestFirst {
            dealt.sort(order, assetsByID: model.assetsByID, sizes: model.sizes)
        }
        deck = dealt
    }

    /// Reorders the dealt cards, decided ones included, so Undo still finds every card this deck swiped.
    private func sort(_ picked: AssetOrder?) {
        order = picked
        model.timelineOrder = picked
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            if let picked {
                deck?.sort(picked, assetsByID: model.assetsByID, sizes: model.sizes)
            } else {
                deck?.shuffle()
            }
            refilter()
        }
    }

    private func decide(_ decision: Decision, for id: AssetID, animated: Bool) {
        lastDecision = decision
        if decision == .keep { keptTick += 1 } else { trashedTick += 1 }
        let commit = {
            model.swipe(decision, for: id, history: &history)
            if let index = open.firstIndex(of: id) { open.remove(at: index) }
        }
        if animated {
            withAnimation(.easeIn(duration: 0.25), commit)
        } else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction, commit)
        }
        if open.isEmpty, router.path.isEmpty {
            router.openApply()
        }
    }

    private func openAround(_ id: AssetID) {
        if router.path.isEmpty { router.path.append(.around(id)) }
    }

    private func choice(for asset: AssetInfo) -> PreviewChoice {
        let decideAndClose = { (decision: Decision) in
            preview = nil
            decide(decision, for: asset.id, animated: true)
        }
        return PreviewChoice(status: nil, actions: [
            .init(title: "Delete", tint: .red) { decideAndClose(.trash) },
            .init(title: "Keep", tint: .keepGreen) { decideAndClose(.keep) },
        ])
    }

    private func header(remaining: Int) -> some View {
        HStack {
            Label("\(remaining) left", systemImage: "square.stack")
                .accessibilityIdentifier("deck.remaining")
            Spacer()
            Label("\(model.pendingSummary.keepCount)", systemImage: "heart.fill")
                .foregroundStyle(.keepGreen)
            Label("\(model.pendingSummary.trashCount)", systemImage: "trash.fill")
                .foregroundStyle(.red)
        }
        .font(.subheadline.weight(.semibold))
        .monospacedDigit()
    }

    private func controls(hasCard: Bool) -> some View {
        // Five buttons, 272 pt, with four 16 pt gaps fit the 343 pt a 375 pt wide screen leaves inside the padding.
        HStack(spacing: 16) {
            roundButton("xmark", tint: .red, size: 64, label: "Delete") {
                if let id = open.first { decide(.trash, for: id, animated: true) }
            }
            .disabled(!hasCard)
            roundButton("arrow.uturn.backward", tint: .orange, size: 48, label: "Undo") {
                guard var current = deck else { return }
                withAnimation(.spring(duration: 0.3)) {
                    model.undo(&history, in: &current)
                    deck = current
                    if let id = current.queue.first, let item = model.assetsByID[id],
                       !model.swipeFilter.includes(item.kind) {
                        model.swipeFilter = .all
                    }
                    refilter()
                }
            }
            .disabled(!history.canUndo(in: model.pending))
            roundButton("square.grid.2x2", tint: .accentColor, size: 48, label: "Around this time", id: "around") {
                if let id = open.first { openAround(id) }
            }
            .disabled(open.first.flatMap { model.assetsByID[$0]?.creationDate } == nil)
            roundButton("rectangle.stack.badge.plus", tint: .accentColor, size: 48, label: "Album") {
                albumTarget = open.first
            }
            .disabled(!hasCard)
            roundButton("heart.fill", tint: .keepGreen, size: 64, label: "Keep") {
                if let id = open.first { decide(.keep, for: id, animated: true) }
            }
            .disabled(!hasCard)
        }
        .padding(.bottom, 8)
    }

    private func roundButton(_ symbol: String, tint: Color, size: CGFloat, label: String, id: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .glassPanel(radius: 80)
                .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier("deck.\(id ?? label.lowercased())")
    }

    private var finished: some View {
        ContentUnavailableView {
            Label("All done here", systemImage: "checkmark.seal.fill")
        } description: {
            Text("No items left to review with this filter.")
        } actions: {
            Button("Review and apply") { router.openApply() }
                .buttonStyle(.borderedProminent)
                .disabled(model.pendingSummary.isEmpty)
        }
    }
}
