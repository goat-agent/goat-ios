#if os(iOS)
import GoatDesign
import GoatSession
import SwiftUI

struct ChatRowView: View {
    let row: ChatRow
    @State private var expanded = false

    var body: some View {
        switch row {
        case let .user(_, text):
            MarkerRow(glyph: "chevron.right", tint: GoatColor.user) {
                Text(text).foregroundStyle(.secondary)
            }
        case let .assistant(_, text, thinking, streaming):
            AssistantRow(text: text, thinking: thinking, streaming: streaming)
        case let .tool(model):
            ToolRowView(model: model)
        case let .shell(_, command, output, running):
            ShellRowView(command: command, output: output, running: running)
        case let .agent(model):
            MarkerRow(glyph: model.done ? (model.ok ? "checkmark" : "xmark") : "wand.and.stars", tint: GoatColor.accent) {
                Text(model.label.isEmpty ? model.agentType : model.label).font(GoatFont.rowTitle)
            }
            .padding(.leading, GoatSpacing.md)
        case let .notice(_, text):
            MarkerRow(glyph: "arrow.right", tint: GoatColor.muted) {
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
                .frame(width: 16)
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
                        Text(thinking)
                            .font(GoatFont.code)
                            .foregroundStyle(.secondary)
                            .frame(maxHeight: 160)
                    } label: {
                        Text("사고 중…").font(GoatFont.caption).foregroundStyle(.secondary)
                    }
                }
                MarkdownText(text + (streaming ? " ▌" : ""))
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
