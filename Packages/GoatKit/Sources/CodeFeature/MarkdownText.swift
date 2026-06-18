#if os(iOS)
import GoatDesign
import SwiftUI

struct MarkdownText: View {
    let raw: String

    init(_ raw: String) { self.raw = raw }

    var body: some View {
        VStack(alignment: .leading, spacing: GoatSpacing.sm) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                switch block {
                case let .text(value):
                    Text(inlineMarkdown(value)).font(GoatFont.messageBody)
                case let .code(value):
                    CodeBlock(value)
                }
            }
        }
    }

    private var blocks: [MarkdownBlock] {
        var result: [MarkdownBlock] = []
        var inCode = false
        var buffer: [Substring] = []

        func flush(asCode: Bool) {
            guard !buffer.isEmpty else { return }
            let joined = buffer.joined(separator: "\n")
            result.append(asCode ? .code(joined) : .text(joined))
            buffer.removeAll()
        }

        for line in raw.split(separator: "\n", omittingEmptySubsequences: false) {
            if line.hasPrefix("```") {
                flush(asCode: inCode)
                inCode.toggle()
            } else {
                buffer.append(line)
            }
        }
        flush(asCode: inCode)
        return result
    }

    private func inlineMarkdown(_ value: String) -> AttributedString {
        (try? AttributedString(markdown: value, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(value)
    }
}

private enum MarkdownBlock {
    case text(String)
    case code(String)
}

private struct CodeBlock: View {
    let code: String

    init(_ code: String) { self.code = code }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Text(code)
                .font(GoatFont.codeBlock)
                .textSelection(.enabled)
                .padding(GoatSpacing.md + GoatSpacing.xxs)
        }
        .goatInlineCode()
    }
}

#endif
