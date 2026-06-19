#if os(iOS)
import GoatDesign
import GoatSession
import SwiftUI

struct ToolRowView: View {
    let model: ToolRowModel
    @State private var expanded: Bool

    init(model: ToolRowModel) {
        self.model = model
        _expanded = State(initialValue: { if case .done(false) = model.status { return true }; return false }())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: GoatSpacing.xs) {
            Button {
                expanded.toggle()
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: GoatSpacing.md) {
                    statusIcon
                        .frame(width: GoatMetrics.glyphColumn)
                    Text(model.primary).font(GoatFont.rowTitle).lineLimit(1)
                    if let detail = model.detail {
                        Text(detail).font(GoatFont.code).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: GoatSpacing.xs)
                    if hasBody {
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                            .font(GoatFont.metaLabel).foregroundStyle(.tertiary)
                    }
                }
            }
            .buttonStyle(.plain)
            .disabled(!hasBody)

            if expanded, hasBody {
                bodyView
                    .padding(.leading, GoatMetrics.glyphColumn + GoatSpacing.md)
            }
        }
        .padding(.vertical, GoatSpacing.xxs)
        .padding(.leading, CGFloat(model.depth) * GoatSpacing.lg)
    }

    private var hasBody: Bool { model.summary != nil || model.image != nil }

    @ViewBuilder private var statusIcon: some View {
        switch model.status {
        case .running:
            ProgressView().controlSize(.mini).tint(GoatColor.tool)
        case let .done(ok):
            Image(systemName: ok ? "checkmark" : "xmark")
                .font(GoatFont.glyph)
                .foregroundStyle(ok ? GoatColor.tool : GoatColor.danger)
        }
    }

    @ViewBuilder private var bodyView: some View {
        if let summary = model.summary {
            ScrollView(.horizontal, showsIndicators: false) {
                Text(summary).font(GoatFont.code).foregroundStyle(.secondary).textSelection(.enabled)
            }
            .padding(GoatSpacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .goatInlineCode()
        }
        if let image = model.image, let data = Data(base64Encoded: image.base64), let ui = UIImage(data: data) {
            Image(uiImage: ui).resizable().scaledToFit().frame(maxHeight: 220)
        }
    }
}

struct ShellRowView: View {
    let command: String
    let output: String
    let running: Bool
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: GoatSpacing.sm) {
            HStack(spacing: GoatSpacing.md) {
                Image(systemName: "terminal")
                    .font(.caption.weight(.bold)).foregroundStyle(GoatColor.shell)
                Text(command.isEmpty ? "shell" : command)
                    .font(GoatFont.shellCommand).lineLimit(expanded ? nil : 1)
                Spacer(minLength: GoatSpacing.xs)
                if running { ProgressView().controlSize(.mini) }
            }
            if !output.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    Text(output)
                        .font(GoatFont.code)
                        .lineLimit(expanded ? nil : 6)
                        .textSelection(.enabled)
                }
                if output.split(separator: "\n").count > 6 {
                    Button(expanded ? "접기" : "더 보기") { expanded.toggle() }
                        .font(GoatFont.caption).buttonStyle(.plain).foregroundStyle(GoatColor.accent)
                }
            }
        }
        .padding(GoatMetrics.cardPadding)
        .goatCardSurface(tint: GoatColor.shell)
    }
}

#endif
