import Foundation
import Testing
@testable import GoatProtocol

private let encoder: JSONEncoder = {
    let e = JSONEncoder()
    e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return e
}()
private let decoder = JSONDecoder()

private func encodeString(_ value: some Encodable) throws -> String {
    String(data: try encoder.encode(value), encoding: .utf8)!
}

@Test func helloEncodesTypeTagged() throws {
    let json = try encodeString(ClientFrame.hello(version: 5))
    #expect(json == #"{"type":"Hello","version":5}"#)
}

@Test func listSessionsEncodesAsTypeOnlyObject() throws {
    let json = try encodeString(ClientFrame.listSessions)
    #expect(json == #"{"type":"ListSessions"}"#)
}

@Test func goodbyeEncodesAsTypeOnlyObject() throws {
    let json = try encodeString(ClientFrame.goodbye)
    #expect(json == #"{"type":"Goodbye"}"#)
}

@Test func submitEncodesFlatWithStringIds() throws {
    let frame = ClientFrame.submit(session: 3, correlation: 100, op: .submitMessage(id: 0, text: "fix the build"))
    let json = try encodeString(frame)
    #expect(json.contains(#""type":"Submit""#))
    #expect(json.contains(#""session":"3""#))
    #expect(json.contains(#""correlation":"100""#))
    #expect(json.contains(#""type":"SubmitMessage""#))
    #expect(json.contains(#""id":"0""#))
    #expect(json.contains(#""text":"fix the build""#))
    #expect(!json.contains(#""attachments""#))
}

@Test func resumeModeUnitAndThread() throws {
    #expect(try encodeString(ResumeMode.new) == #"{"type":"New"}"#)
    #expect(try encodeString(ResumeMode.latest) == #"{"type":"Latest"}"#)
    #expect(try encodeString(ResumeMode.thread(threadId: 42)) == #"{"thread_id":42,"type":"Thread"}"#)
}

@Test func opUnitVariantsEncodeAsTypeOnly() throws {
    #expect(try encodeString(Op.clear) == #"{"type":"Clear"}"#)
    #expect(try encodeString(Op.listThreads) == #"{"type":"ListThreads"}"#)
    #expect(try encodeString(Op.resumeLatest) == #"{"type":"ResumeLatest"}"#)
    #expect(try encodeString(Op.shutdown) == #"{"type":"Shutdown"}"#)
}

@Test func opAnswerEncodesFlatWithStringIds() throws {
    let json = try encodeString(Op.answer(id: 5, call: 7, answers: ["yes"]))
    #expect(json == #"{"answers":["yes"],"call":"7","id":"5","type":"Answer"}"#)
}

@Test func taskIdEncodesAsString() throws {
    #expect(try encodeString(TaskId(42)) == #""42""#)
}

@Test func sessionIdEncodesAsString() throws {
    #expect(try encodeString(SessionId(7)) == #""7""#)
}

@Test func taskIdDecodesFromStringAndNumber() throws {
    #expect(try decoder.decode(TaskId.self, from: #""42""#.data(using: .utf8)!) == 42)
    #expect(try decoder.decode(TaskId.self, from: #"42"#.data(using: .utf8)!) == 42)
}

@Test func decodesWelcomeWithStringClientId() throws {
    let data = #"{"type":"Welcome","version":5,"client_id":"7"}"#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .welcome(version, clientId) = frame else { Issue.record("not welcome"); return }
    #expect(version == 5)
    #expect(clientId == 7)
}

@Test func unknownServerFrameIsAbsorbed() throws {
    let data = #"{"type":"BrandNewFrame","x":1}"#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case .unknown("BrandNewFrame") = frame else { Issue.record("expected unknown frame"); return }
}

@Test func decodesEventTextDeltaFlat() throws {
    let data = #"{"type":"Event","session":"3","seq":12,"event":{"type":"TextDelta","id":"5","chunk":"hel"}}"#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .event(session, seq, event) = frame else { Issue.record("not event"); return }
    #expect(session == 3)
    #expect(seq == 12)
    #expect(event == .textDelta(id: 5, chunk: "hel"))
}

@Test func unknownEventIsAbsorbed() throws {
    let data = #"{"type":"Event","session":"1","seq":1,"event":{"type":"SomethingNew","x":1}}"#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .event(_, _, event) = frame, case .unknown("SomethingNew") = event else {
        Issue.record("expected absorbed unknown event"); return
    }
}

@Test func decodesSnapshotFlatWithStringIds() throws {
    let data = #"""
    {"type":"Snapshot","session":"3","watermark":0,"target":null,"transcript":[{"type":"User","text":"hi"},{"type":"Assistant","text":"yo"}],"context_tokens":8421,"compaction_threshold":160000}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .snapshot(snap) = frame else { Issue.record("not snapshot"); return }
    #expect(snap.session == 3)
    #expect(snap.contextTokens == 8421)
    #expect(snap.transcript == [.user(text: "hi", attachments: []), .assistant("yo")])
}

@Test func decodesSessionsWithTypeTaggedState() throws {
    let data = #"""
    {"type":"Sessions","sessions":[{"session":"1","cwd":"/home/me/proj","state":{"type":"Active"},"windows":1,"age_ms":12000,"tokens":8421}]}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .sessions(list) = frame else { Issue.record("not sessions"); return }
    #expect(list.count == 1)
    #expect(list[0].state == .active)
    #expect(list[0].cwd == "/home/me/proj")
    #expect(list[0].session == 1)
}

@Test func decodesThreadsFrame() throws {
    let data = #"""
    {"type":"Threads","threads":[{"thread_id":9,"cwd":"/x","title":"Fix","model":"gpt","updated_at":123,"live":"2","state":{"type":"Idle"}}]}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .threads(threads) = frame else { Issue.record("not threads"); return }
    #expect(threads[0].threadId == 9)
    #expect(threads[0].live == 2)
    #expect(threads[0].state == .idle)
}

@Test func decodesDirectoryWithTypeTaggedKind() throws {
    let data = #"""
    {"type":"Directory","path":"/home/me","children":[{"name":"proj","kind":{"type":"Directory"}},{"name":"notes.md","kind":{"type":"File"}}]}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .directory(path, children) = frame else { Issue.record("not directory"); return }
    #expect(path == "/home/me")
    #expect(children == [DirEntry(name: "proj", kind: .directory), DirEntry(name: "notes.md", kind: .file)])
}

@Test func decodesAskStartedFlat() throws {
    let data = #"""
    {"type":"Event","session":"1","seq":3,"event":{"type":"AskStarted","id":"5","call":"9","questions":[{"question":"Pick?","options":[{"label":"yes"}],"multiple":false}]}}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .event(_, _, .askStarted(id, call, questions)) = frame else { Issue.record("not ask"); return }
    #expect(id == 5)
    #expect(call == 9)
    #expect(questions == [AskQuestion(question: "Pick?", options: [AskOption(label: "yes", description: nil)], multiple: false)])
}

@Test func decodesUsageAndRetryingCurrentShape() throws {
    let usageData = #"""
    {"type":"Event","session":"1","seq":4,"event":{"type":"Usage","id":"5","provider":"openai","account":"default","usage":{"input_tokens":10,"output_tokens":20,"cache_read_tokens":3,"cache_write_tokens":4},"context_window":100,"compaction_threshold":80}}
    """#.data(using: .utf8)!
    let usageFrame = try decoder.decode(ServerFrame.self, from: usageData)
    guard case let .event(_, _, .usage(_, provider, account, usage, contextWindow, compactionThreshold)) = usageFrame else { Issue.record("not usage"); return }
    #expect(provider == "openai")
    #expect(account == "default")
    #expect(usage.inputTokens == 10)
    #expect(contextWindow == 100)
    #expect(compactionThreshold == 80)

    let retryData = #"""
    {"type":"Event","session":"1","seq":5,"event":{"type":"Retrying","id":"5","attempt":2,"max_attempts":3,"delay_ms":1000,"reason":"rate limit"}}
    """#.data(using: .utf8)!
    let retryFrame = try decoder.decode(ServerFrame.self, from: retryData)
    guard case let .event(_, _, .retrying(_, attempt, maxAttempts, delayMs, reason)) = retryFrame else { Issue.record("not retrying"); return }
    #expect(attempt == 2)
    #expect(maxAttempts == 3)
    #expect(delayMs == 1000)
    #expect(reason == "rate limit")
}

@Test func clientFrameRoundTrips() throws {
    let frame = ClientFrame.openSession(cwd: "/x", resume: .latest)
    let json = try encodeString(frame)
    #expect(json == #"{"cwd":"/x","resume":{"type":"Latest"},"type":"OpenSession"}"#)
}

@Test func processIdEncodesAsString() throws {
    #expect(try encodeString(ProcessId(7)) == #""7""#)
}

@Test func opProcessKillEncodesFlatWithStringId() throws {
    #expect(try encodeString(Op.processKill(process: 3)) == #"{"process":"3","type":"ProcessKill"}"#)
}

@Test func opProcessWatchEncodesFlat() throws {
    #expect(try encodeString(Op.processWatch(process: 4, on: true)) == #"{"on":true,"process":"4","type":"ProcessWatch"}"#)
}

@Test func decodesProcessStartedEvent() throws {
    let data = #"{"type":"Event","session":"1","seq":1,"event":{"type":"ProcessStarted","process":"9","command":"pnpm dev","watched":false}}"#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .event(_, _, .processStarted(process, command, watched)) = frame else { Issue.record("not processStarted"); return }
    #expect(process == 9)
    #expect(command == "pnpm dev")
    #expect(watched == false)
}

@Test func decodesProcessExitedWithoutCode() throws {
    let data = #"{"type":"Event","session":"1","seq":2,"event":{"type":"ProcessExited","process":"9","reason":"killed"}}"#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .event(_, _, .processExited(process, code, reason)) = frame else { Issue.record("not processExited"); return }
    #expect(process == 9)
    #expect(code == nil)
    #expect(reason == .killed)
}

@Test func decodesProcessListChangedWithStates() throws {
    let data = #"""
    {"type":"Event","session":"1","seq":3,"event":{"type":"ProcessListChanged","processes":[{"id":"1","command":"pnpm dev","state":"running","watched":true},{"id":"2","command":"build","state":"exited","watched":false,"exit_code":0}]}}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .event(_, _, .processListChanged(processes)) = frame else { Issue.record("not processListChanged"); return }
    #expect(processes.count == 2)
    #expect(processes[0].state == .running)
    #expect(processes[0].watched == true)
    #expect(processes[1].state == .exited)
    #expect(processes[1].exitCode == 0)
}

@Test func processStateAndReasonAbsorbUnknown() throws {
    let state = try decoder.decode(ProcessState.self, from: #""paused""#.data(using: .utf8)!)
    #expect(state == .unknown("paused"))
    let reason = try decoder.decode(ProcessExitReason.self, from: #""oom""#.data(using: .utf8)!)
    #expect(reason == .unknown("oom"))
}

@Test func decodesSnapshotProcessAndThinkingTranscript() throws {
    let data = #"""
    {"type":"Snapshot","session":"1","watermark":0,"target":null,"transcript":[{"type":"Thinking","text":"pondering"},{"type":"Process","command":"pnpm dev","output":"ready"}],"context_tokens":null,"compaction_threshold":null}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .snapshot(snap) = frame else { Issue.record("not snapshot"); return }
    #expect(snap.transcript == [.thinking(text: "pondering"), .process(command: "pnpm dev", output: "ready")])
}

@Test func unknownTranscriptEntryIsAbsorbed() throws {
    let data = #"""
    {"type":"Snapshot","session":"1","watermark":0,"target":null,"transcript":[{"type":"FutureEntry","x":1}],"context_tokens":null,"compaction_threshold":null}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .snapshot(snap) = frame else { Issue.record("not snapshot"); return }
    #expect(snap.transcript == [.unknown("FutureEntry")])
}

@Test func decodesSnapshotWithV6Fields() throws {
    let data = #"""
    {"type":"Snapshot","session":"1","watermark":0,"target":null,"transcript":[],"context_tokens":null,"compaction_threshold":null,"skills":[],"accounts":[],"model_list":[],"selected":{"provider":"openai","model":"gpt","account":"default"},"rate_limits":[{"provider":"openai","account":"default","snapshot":{"windows":[],"representative":null},"cached_at":123}]}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .snapshot(snap) = frame else { Issue.record("not snapshot"); return }
    #expect(snap.selected?.model == "gpt")
    #expect(snap.rateLimits.count == 1)
    #expect(snap.rateLimits[0].cachedAt == 123)
}

@Test func decodesSnapshotWithoutV6FieldsUsesDefaults() throws {
    let data = #"""
    {"type":"Snapshot","session":"1","watermark":0,"target":null,"transcript":[],"context_tokens":null,"compaction_threshold":null}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .snapshot(snap) = frame else { Issue.record("not snapshot"); return }
    #expect(snap.skills.isEmpty)
    #expect(snap.accounts.isEmpty)
    #expect(snap.modelList.isEmpty)
    #expect(snap.selected == nil)
    #expect(snap.rateLimits.isEmpty)
}

@Test func effortRoundTripsAndAbsorbsUnknown() throws {
    #expect(try encodeString(Effort.xhigh) == #""xhigh""#)
    #expect(try decoder.decode(Effort.self, from: #""high""#.data(using: .utf8)!) == .high)
    #expect(try decoder.decode(Effort.self, from: #""ultra""#.data(using: .utf8)!) == .unknown("ultra"))
}

@Test func authMethodRoundTripsAndAbsorbsUnknown() throws {
    #expect(try encodeString(AuthMethod.apiKeyOrOAuth) == #""api_key_or_oauth""#)
    #expect(try decoder.decode(AuthMethod.self, from: #""oauth""#.data(using: .utf8)!) == .oAuth)
    #expect(try decoder.decode(AuthMethod.self, from: #""passkey""#.data(using: .utf8)!) == .unknown("passkey"))
}
