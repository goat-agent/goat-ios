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

    @FocusState private var focused: Bool

    private var trimmed: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSend: Bool { !trimmed.isEmpty }

    var body: some View {
        HStack(alignment: .bottom, spacing: GoatSpacing.sm) {
            modeButton
            TextField(placeholder, text: $draft, axis: .vertical)
                .lineLimit(1...6)
                .textFieldStyle(.plain)
                .focused($focused)
                .disabled(blocked)
                .frame(minHeight: GoatMetrics.composerControl)
            actionButton
        }
        .padding(.leading, GoatSpacing.sm)
        .padding(.trailing, GoatSpacing.xs)
        .padding(.vertical, GoatSpacing.xs)
        .goatFloatingSurface(cornerRadius: GoatRadius.pill)
        .padding(.horizontal, GoatSpacing.screenGutter)
        .padding(.bottom, GoatSpacing.md)
    }

    private var placeholder: String {
        blocked ? "에이전트 응답 대기 중" : "메시지 입력…"
    }

    private var modeButton: some View {
        Button(action: onToggleMode) {
            HStack(spacing: GoatSpacing.xs) {
                Image(systemName: "list.bullet.rectangle")
                    .font(.footnote)
                if mode == .plan {
                    Text("Plan").font(GoatFont.metaLabel.weight(.semibold))
                }
            }
            .foregroundStyle(mode == .plan ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
            .padding(.horizontal, mode == .plan ? GoatSpacing.md : GoatSpacing.sm)
            .frame(height: GoatMetrics.composerControl)
            .background {
                if mode == .plan {
                    Capsule().fill(GoatColor.plan)
                }
            }
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.15), value: mode)
        .accessibilityLabel("Plan 모드")
        .accessibilityValue(mode == .plan ? "켜짐" : "꺼짐")
    }

    @ViewBuilder private var actionButton: some View {
        if busy {
            Button(action: onInterrupt) {
                Image(systemName: "stop.circle.fill")
                    .font(.title2)
                    .foregroundStyle(GoatColor.danger)
                    .frame(width: GoatMetrics.composerControl, height: GoatMetrics.composerControl)
            }
            .buttonStyle(.plain)
        } else {
            Button {
                guard canSend else { return }
                onSend(trimmed)
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(canSend ? AnyShapeStyle(GoatColor.accent) : AnyShapeStyle(.tertiary))
                    .frame(width: GoatMetrics.composerControl, height: GoatMetrics.composerControl)
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .animation(.easeOut(duration: 0.15), value: canSend)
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
            .padding(.horizontal, GoatSpacing.screenGutter)
        }
        .padding(.bottom, GoatSpacing.xs)
    }
}

#endif
