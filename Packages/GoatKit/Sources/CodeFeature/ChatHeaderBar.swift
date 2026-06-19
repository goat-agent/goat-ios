#if os(iOS)
import GoatDesign
import GoatProtocol
import GoatSession
import SwiftUI

struct ChatHeaderBar: View {
    let state: SessionState

    var body: some View {
        HStack(spacing: GoatSpacing.md) {
            StateDot(state: state.liveState)
            if let target = state.target {
                Text("\(target.model)").font(GoatFont.caption.weight(.medium)).lineLimit(1).layoutPriority(1)
            }
            Spacer(minLength: GoatSpacing.xs)
            if state.presence.count > 1 {
                Label("\(state.presence.count)", systemImage: "person.2.fill")
                    .font(GoatFont.metaLabel).foregroundStyle(.secondary)
            }
            if state.mode == .plan {
                Text("PLAN").font(GoatFont.metaLabel.weight(.bold))
                    .padding(.horizontal, GoatSpacing.sm).padding(.vertical, GoatSpacing.xxs)
                    .background(GoatColor.plan.opacity(GoatSurface.tintMedium), in: Capsule())
                    .foregroundStyle(GoatColor.plan)
            }
            ContextMeter(tokens: state.contextTokens, threshold: state.compactionThreshold)
        }
        .padding(.horizontal, GoatSpacing.screenGutter)
        .padding(.vertical, GoatSpacing.md)
    }
}

struct StateDot: View {
    let state: SessionLiveState

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: GoatMetrics.stateDot, height: GoatMetrics.stateDot)
            .accessibilityLabel(label)
    }

    private var color: Color {
        switch state {
        case .idle: GoatColor.muted
        case .active: GoatColor.success
        case .waitingOnAsk: GoatColor.tool
        }
    }

    private var label: String {
        switch state {
        case .idle: "대기 중"
        case .active: "작업 중"
        case .waitingOnAsk: "응답 대기"
        }
    }
}

struct ContextMeter: View {
    let tokens: UInt32?
    let threshold: UInt32?

    var body: some View {
        if let tokens, let threshold, threshold > 0 {
            let pct = min(100, Double(tokens) / Double(threshold) * 100)
            HStack(spacing: GoatSpacing.xs) {
                RoundedRectangle(cornerRadius: GoatRadius.tight)
                    .fill(.quaternary)
                    .frame(width: GoatMetrics.meterWidth, height: GoatMetrics.meterHeight)
                    .overlay(alignment: .leading) {
                        RoundedRectangle(cornerRadius: GoatRadius.tight)
                            .fill(pct.meterColor)
                            .frame(width: GoatMetrics.meterWidth * pct / 100, height: GoatMetrics.meterHeight)
                    }
                Text("\(Int(pct))%")
                    .font(GoatFont.metaLabel)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }
}

#endif
