#if os(iOS)
import GoatDesign
import GoatProtocol
import GoatSession
import SwiftUI

public struct ChatView: View {
    @State private var store: SessionStore
    @State private var draft = ""
    @State private var pinnedToBottom = true
    private let title: String?

    public init(store: SessionStore, title: String? = nil) {
        _store = State(initialValue: store)
        self.title = title
    }

    public var body: some View {
        VStack(spacing: 0) {
            ChatHeaderBar(state: store.state)
            Divider()
            transcript
            composerArea
        }
        .navigationTitle(title ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: planBinding) { plan in
            PlanSheet(plan: plan) { decision in
                Task { await store.resolvePlan(decision) }
            }
        }
        .task { await store.resync() }
    }

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: GoatSpacing.xs) {
                    ForEach(store.state.rows) { row in
                        ChatRowView(row: row).id(row.id)
                    }
                    Color.clear.frame(height: 1).id(bottomAnchor)
                }
                .padding(.horizontal, GoatSpacing.screenGutter)
                .padding(.vertical, GoatSpacing.md)
            }
            .onChange(of: store.state.rows.count) {
                if pinnedToBottom { withAnimation(.easeOut(duration: GoatMetrics.quickAnimation)) { proxy.scrollTo(bottomAnchor, anchor: .bottom) } }
            }
        }
    }

    @ViewBuilder private var composerArea: some View {
        if let activity = store.state.activity {
            ActivityStrip(activity: activity)
        }
        if let ask = store.state.ask {
            AskCard(ask: ask) { answers in
                Task { await store.answer(answers) }
            }
        }
        if !store.state.queued.isEmpty {
            QueuedStrip(messages: store.state.queued) { id in
                Task { await store.dequeue(id) }
            }
        }
        Composer(
            draft: $draft,
            mode: store.state.mode,
            busy: store.state.liveState == .active,
            blocked: store.state.liveState == .waitingOnAsk,
            onSend: { text in Task { await store.send(text) }; draft = "" },
            onInterrupt: { Task { await store.interrupt() } },
            onToggleMode: { Task { await store.setMode(store.state.mode == .plan ? .normal : .plan) } }
        )
    }

    private var bottomAnchor: String { "bottom-anchor" }

    private var planBinding: Binding<PendingPlan?> {
        Binding(get: { store.state.plan }, set: { _ in })
    }
}

extension PendingPlan: Identifiable {
    public var id: UInt64 { call.rawValue }
}

struct ActivityStrip: View {
    let activity: SessionActivity

    var body: some View {
        HStack(spacing: GoatSpacing.md) {
            ProgressView().controlSize(.mini)
            Text(message).font(GoatFont.caption).foregroundStyle(.secondary).lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, GoatSpacing.screenGutter)
        .padding(.vertical, GoatSpacing.xs)
    }

    private var message: String {
        switch activity {
        case let .retrying(attempt, maxAttempts, reason):
            let suffix = reason.isEmpty ? "" : ": \(reason)"
            return "재시도 중 (\(attempt)/\(maxAttempts))\(suffix)"
        case .compacting:
            return "컨텍스트 압축 중…"
        }
    }
}

#endif
