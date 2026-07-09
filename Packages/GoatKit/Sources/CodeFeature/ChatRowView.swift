#if os(iOS)
import GoatDesign
import GoatProtocol
import GoatSession
import SwiftUI

struct ChatRowView: View {
    let row: ChatRow

    var body: some View {
        switch row {
        case let .user(_, text):
            MarkerRow(glyph: "chevron.right", tint: GoatColor.user) {
                Text(text).foregroundStyle(.secondary)
            }
        case let .assistant(_, text, thinking, streaming):
            AssistantRow(text: text, thinking: thinking, streaming: streaming)
        case let .thinking(_, text):
            ThinkingRow(text: text)
        case let .tool(model):
            ToolRowView(model: model)
        case let .shell(_, command, output, running):
            ShellRowView(command: command, output: output, running: running)
        case let .agent(model):
            MarkerRow(glyph: agentGlyph(model), tint: agentTint(model)) {
                Text(model.label.isEmpty ? model.agentType : model.label).font(GoatFont.rowTitle)
            }
            .padding(.leading, GoatSpacing.md)
        case let .notice(_, text, kind):
            MarkerRow(glyph: noticeGlyph(kind), tint: noticeTint(kind)) {
                Text(text).font(.footnote).foregroundStyle(.secondary)
            }
        case let .error(_, text):
            MarkerRow(glyph: "xmark.octagon", tint: GoatColor.danger) {
                Text(text).font(.callout).foregroundStyle(GoatColor.danger)
            }
        case let .compaction(_, before, after):
            CompactionRow(before: before, after: after)
        }
    }

    private func agentGlyph(_ model: AgentRowModel) -> String {
        guard model.done else { return "wand.and.stars" }
        return model.ok ? "checkmark" : "xmark"
    }

    private func agentTint(_ model: AgentRowModel) -> Color {
        model.done && !model.ok ? GoatColor.danger : GoatColor.accent
    }

    private func noticeGlyph(_ kind: NotifyKind) -> String {
        switch kind {
        case .info: "info.circle"
        case .success: "checkmark.circle"
        case .error: "exclamationmark.circle"
        }
    }

    private func noticeTint(_ kind: NotifyKind) -> Color {
        switch kind {
        case .info: GoatColor.muted
        case .success: GoatColor.success
        case .error: GoatColor.danger
        }
    }
}

struct MarkerRow<Content: View>: View {
    let glyph: String
    let tint: Color
    @ViewBuilder var content: Content

    var body: some View {
        HStack(alignment: .top, spacing: GoatSpacing.md) {
            Image(systemName: glyph)
                .font(GoatFont.glyph)
                .foregroundStyle(tint)
                .frame(width: GoatMetrics.glyphColumn)
                .padding(.top, GoatSpacing.xxs + 1)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, GoatSpacing.xxs)
    }
}

private struct AssistantRow: View {
    let text: String
    let thinking: String
    let streaming: Bool
    @State private var showThinking = false

    var body: some View {
        MarkerRow(glyph: "circle.fill", tint: GoatColor.agent) {
            VStack(alignment: .leading, spacing: GoatSpacing.sm) {
                if !thinking.isEmpty {
                    DisclosureGroup(isExpanded: $showThinking) {
                        ScrollView {
                            Text(thinking)
                                .font(GoatFont.code)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxHeight: GoatMetrics.thinkingMaxHeight)
                    } label: {
                        Text("사고 중…").font(GoatFont.caption).foregroundStyle(.secondary)
                    }
                }
                MarkdownText(text + (streaming ? " ▌" : ""))
            }
        }
    }
}

private struct ThinkingRow: View {
    let text: String
    @State private var expanded = false

    var body: some View {
        MarkerRow(glyph: "circle.dotted", tint: GoatColor.muted) {
            DisclosureGroup(isExpanded: $expanded) {
                ScrollView {
                    Text(text)
                        .font(GoatFont.code)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: GoatMetrics.thinkingMaxHeight)
            } label: {
                Text("사고 과정").font(GoatFont.caption).foregroundStyle(.secondary)
            }
        }
    }
}

private struct CompactionRow: View {
    let before: UInt32
    let after: UInt32

    var body: some View {
        HStack(spacing: GoatSpacing.md) {
            Rectangle().fill(.quaternary).frame(height: 1)
            Text("컨텍스트 압축 \(before)→\(after)")
                .font(GoatFont.metaLabel)
                .foregroundStyle(.secondary)
                .fixedSize()
            Rectangle().fill(.quaternary).frame(height: 1)
        }
        .padding(.vertical, GoatSpacing.xs)
    }
}

#endif
