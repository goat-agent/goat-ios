#if os(iOS)
import GoatDesign
import GoatProtocol
import GoatSession
import SwiftUI

struct AskCard: View {
    let ask: PendingAsk
    let onAnswer: ([String]) -> Void

    @State private var current = 0
    @State private var singleChoice: [Int: Int] = [:]
    @State private var multiChoice: [Int: Set<Int>] = [:]
    @State private var freeText: [Int: String] = [:]

    var body: some View {
        VStack(alignment: .leading, spacing: GoatSpacing.sm + GoatSpacing.xs) {
            if ask.questions.count > 1 {
                Text("\(current + 1) / \(ask.questions.count)")
                    .font(GoatFont.metaLabel).foregroundStyle(.secondary)
            }
            let question = ask.questions[current]
            Text(question.question).font(GoatFont.rowTitle).foregroundStyle(GoatColor.agent)
            answerControl(question)
            HStack {
                Spacer()
                Button(isLast ? "전송" : "다음") { advance() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(GoatMetrics.cardPadding)
        .goatFloatingSurface()
        .padding(.horizontal, GoatSpacing.md)
        .padding(.bottom, GoatSpacing.sm)
    }

    @ViewBuilder private func answerControl(_ question: AskQuestion) -> some View {
        if question.options.isEmpty {
            TextField("답변", text: bindingFree(current), axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.roundedBorder)
        } else if question.multiple {
            ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                Button { toggleMulti(index) } label: {
                    HStack {
                        Image(systemName: (multiChoice[current]?.contains(index) ?? false) ? "checkmark.square.fill" : "square")
                        optionLabel(option)
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
            }
        } else {
            ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                Button { singleChoice[current] = index } label: {
                    HStack {
                        Image(systemName: singleChoice[current] == index ? "largecircle.fill.circle" : "circle")
                        optionLabel(option)
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder private func optionLabel(_ option: AskOption) -> some View {
        VStack(alignment: .leading, spacing: GoatSpacing.xxs - 1) {
            Text(option.label)
            if let description = option.description {
                Text(description).font(GoatFont.metaLabel).foregroundStyle(.secondary)
            }
        }
    }

    private var isLast: Bool { current == ask.questions.count - 1 }

    private func advance() {
        if isLast {
            onAnswer(ask.questions.indices.map(answerFor))
        } else {
            current += 1
        }
    }

    private func answerFor(_ index: Int) -> String {
        let question = ask.questions[index]
        if question.options.isEmpty {
            return freeText[index] ?? ""
        } else if question.multiple {
            let selected = (multiChoice[index] ?? []).sorted().map { question.options[$0].label }
            return selected.joined(separator: ", ")
        } else if let choice = singleChoice[index] {
            return question.options[choice].label
        }
        return ""
    }

    private func toggleMulti(_ index: Int) {
        var set = multiChoice[current] ?? []
        if set.contains(index) { set.remove(index) } else { set.insert(index) }
        multiChoice[current] = set
    }

    private func bindingFree(_ index: Int) -> Binding<String> {
        Binding(get: { freeText[index] ?? "" }, set: { freeText[index] = $0 })
    }
}

#endif
