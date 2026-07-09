import Foundation
import GoatProtocol
import Testing
@testable import GoatSession

private func snapshot(
    transcript: [TranscriptEntry] = [],
    watermark: UInt64 = 0
) -> Snapshot {
    Snapshot(
        session: 1, watermark: watermark, target: nil,
        transcript: transcript, contextTokens: nil, compactionThreshold: nil
    )
}

@Test func snapshotPopulatesTranscript() {
    var reducer = SessionReducer()
    reducer.applySnapshot(snapshot(transcript: [.user(text: "hi", attachments: []), .assistant("yo")]))
    #expect(reducer.state.rows.count == 2)
    guard case .user(_, "hi") = reducer.state.rows[0] else { Issue.record("row0"); return }
    guard case .assistant(_, "yo", _, _) = reducer.state.rows[1] else { Issue.record("row1"); return }
}

@Test func textDeltaAccumulatesIntoOneRow() {
    var reducer = SessionReducer()
    reducer.applySnapshot(snapshot())
    #expect(reducer.apply(seq: 0, event: .taskStarted(id: 5)) == .applied)
    #expect(reducer.apply(seq: 1, event: .textDelta(id: 5, chunk: "hel")) == .applied)
    #expect(reducer.apply(seq: 2, event: .textDelta(id: 5, chunk: "lo")) == .applied)
    #expect(reducer.state.rows.count == 1)
    guard case .assistant(_, "hello", _, true) = reducer.state.rows[0] else { Issue.record("merge"); return }
    #expect(reducer.apply(seq: 3, event: .textDone(id: 5, text: "hello world")) == .applied)
    guard case .assistant(_, "hello world", _, false) = reducer.state.rows[0] else { Issue.record("done"); return }
}

@Test func toolStartedThenDoneUpdatesSameRow() {
    var reducer = SessionReducer()
    reducer.applySnapshot(snapshot())
    let call = ToolCall(id: 9, name: "edit", display: ToolDisplay(primary: "Edit f.rs", detail: "+1"))
    _ = reducer.apply(seq: 0, event: .toolStarted(id: 5, call: call))
    #expect(reducer.state.rows.count == 1)
    guard case let .tool(running) = reducer.state.rows[0], running.status == .running else { Issue.record("running"); return }
    _ = reducer.apply(seq: 1, event: .toolDone(id: 5, call: 9, outcome: ToolOutcome(ok: true, summary: "done", image: nil)))
    #expect(reducer.state.rows.count == 1)
    guard case let .tool(done) = reducer.state.rows[0], done.status == .done(ok: true), done.summary == "done" else { Issue.record("done"); return }
}

@Test func seqGapTriggersResync() {
    var reducer = SessionReducer()
    reducer.applySnapshot(snapshot())
    #expect(reducer.apply(seq: 0, event: .taskStarted(id: 1)) == .applied)
    #expect(reducer.apply(seq: 5, event: .taskStarted(id: 1)) == .needsResync)
}

@Test func eventsBelowWatermarkIgnored() {
    var reducer = SessionReducer()
    reducer.applySnapshot(snapshot(watermark: 10))
    #expect(reducer.apply(seq: 3, event: .taskStarted(id: 1)) == .ignored)
    #expect(reducer.apply(seq: 10, event: .taskStarted(id: 1)) == .applied)
}

@Test func askSetsWaitingState() {
    var reducer = SessionReducer()
    reducer.applySnapshot(snapshot())
    _ = reducer.apply(seq: 0, event: .askStarted(id: 5, call: 9, questions: [AskQuestion(question: "Pick?")]))
    #expect(reducer.state.liveState == .waitingOnAsk)
    #expect(reducer.state.ask?.call == 9)
    _ = reducer.apply(seq: 1, event: .askDismissed(id: 5, call: 9))
    #expect(reducer.state.ask == nil)
}

@Test func queuedMessageAddedAndDequeued() {
    var reducer = SessionReducer()
    reducer.applySnapshot(snapshot())
    _ = reducer.apply(seq: 0, event: .userMessage(id: 7, text: "steer", attachments: []))
    #expect(reducer.state.queued.map(\.id) == [7])
    _ = reducer.apply(seq: 1, event: .messageDequeued(id: 7, text: "steer", attachments: []))
    #expect(reducer.state.queued.isEmpty)
}

@Test func snapshotRendersThinkingAndProcessRows() {
    var reducer = SessionReducer()
    reducer.applySnapshot(snapshot(transcript: [
        .thinking(text: "pondering"),
        .process(command: "pnpm dev", output: "ready"),
    ]))
    #expect(reducer.state.rows.count == 2)
    guard case .thinking(_, "pondering") = reducer.state.rows[0] else { Issue.record("thinking"); return }
    guard case .shell(_, "pnpm dev", "ready", false) = reducer.state.rows[1] else { Issue.record("process"); return }
}

@Test func processLifecycleEventsAreIgnored() {
    var reducer = SessionReducer()
    reducer.applySnapshot(snapshot())
    #expect(reducer.apply(seq: 0, event: .processStarted(process: 1, command: "pnpm dev", watched: false)) == .applied)
    #expect(reducer.apply(seq: 1, event: .processOutput(process: 1, chunk: "line")) == .applied)
    #expect(reducer.apply(seq: 2, event: .processListChanged(processes: [])) == .applied)
    #expect(reducer.apply(seq: 3, event: .processExited(process: 1, code: 0, reason: .natural)) == .applied)
    #expect(reducer.state.rows.isEmpty)
}
