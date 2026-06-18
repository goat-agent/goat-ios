#if os(iOS)
import GoatDesign
import GoatProtocol
import GoatSession
import SwiftUI

struct Composer: View {
    @Binding var draft: String
    let mode: Mode
    let busy: Bool
    let blocked: Bool
    let onSend: (String) -> Void
    let onInterrupt: () -> Void
    let onToggleMode: () -> Void

    var body: some View {
        HStack(alignment: .bottom, spacing: GoatSpacing.md) {
            Button(action: onToggleMode) {
                Image(systemName: mode == .plan ? "list.bullet.clipboard.fill" : "list.bullet.clipboard")
                    .foregroundStyle(mode == .plan ? GoatColor.plan : .secondary)
            }
            .buttonStyle(.plain)

            TextField(placeholder, text: $draft, axis: .vertical)
                .lineLimit(1...5)
                .textFieldStyle(.plain)
                .disabled(blocked)
                .padding(.horizontal, GoatSpacing.lg)
                .padding(.vertical, GoatSpacing.md)
                .background(.quaternary.opacity(GoatSurface.fillRegular), in: Capsule())

            actionButton
        }
        .padding(.horizontal, GoatSpacing.lg)
        .padding(.vertical, GoatSpacing.md)
        .goatFloatingSurface(cornerRadius: GoatRadius.pill)
        .padding(.horizontal, GoatSpacing.screenGutter)
        .padding(.bottom, GoatSpacing.md)
    }

    private var placeholder: String {
        blocked ? "에이전트 응답 대기 중" : "메시지 입력…"
    }

    @ViewBuilder private var actionButton: some View {
        if busy {
            Button(action: onInterrupt) {
                Image(systemName: "stop.fill").foregroundStyle(GoatColor.danger)
            }
            .buttonStyle(.plain)
        } else {
            Button {
                let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return }
                onSend(text)
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(draft.isEmpty ? AnyShapeStyle(.tertiary) : AnyShapeStyle(GoatColor.accent))
            }
            .buttonStyle(.plain)
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }
}

struct QueuedStrip: View {
    let messages: [QueuedMessage]
    let onDequeue: (TaskId) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: GoatSpacing.sm) {
                ForEach(messages) { message in
                    HStack(spacing: GoatSpacing.xs) {
                        Text(message.text).font(GoatFont.caption).lineLimit(1)
                        Button { onDequeue(message.id) } label: {
                            Image(systemName: "xmark.circle.fill").font(GoatFont.metaLabel)
                        }
                        .buttonStyle(.plain)
                    }
                    .goatChip()
                }
            }
            .padding(.horizontal, GoatSpacing.lg)
        }
        .padding(.bottom, GoatSpacing.xs)
    }
}

#endif
