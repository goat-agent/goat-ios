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

// MARK: - Encoding (type-tagged, flat, string ids)

@Test func helloEncodesTypeTagged() throws {
    let json = try encodeString(ClientFrame.hello(version: 3))
    #expect(json == #"{"type":"Hello","version":3}"#)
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
}

@Test func resumeModeUnitAndThread() throws {
    #expect(try encodeString(ResumeMode.new) == #"{"type":"New"}"#)
    #expect(try encodeString(ResumeMode.latest) == #"{"type":"Latest"}"#)
    #expect(try encodeString(ResumeMode.thread(threadId: 42)) == #"{"thread_id":42,"type":"Thread"}"#)
}

@Test func opClearLikeUnitsAreNotPresentButResolvePlanRejectIsFlat() throws {
    let json = try encodeString(Op.resolvePlan(id: 5, call: 7, decision: .reject(feedback: "no")))
    #expect(json.contains(#""type":"ResolvePlan""#))
    #expect(json.contains(#""id":"5""#))
    #expect(json.contains(#""call":"7""#))
    #expect(json.contains(#""decision":{"feedback":"no","type":"Reject"}"#))
}

@Test func planDecisionApproveIsTypeOnly() throws {
    #expect(try encodeString(PlanDecision.approve) == #"{"type":"Approve"}"#)
}

@Test func taskIdEncodesAsString() throws {
    #expect(try encodeString(TaskId(42)) == #""42""#)
}

@Test func sessionIdEncodesAsString() throws {
    #expect(try encodeString(SessionId(7)) == #""7""#)
}

// MARK: - Decoding (type-tagged, flat, string ids)

@Test func decodesWelcomeWithStringClientId() throws {
    let data = #"{"type":"Welcome","version":3,"client_id":"7"}"#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .welcome(version, clientId) = frame else { Issue.record("not welcome"); return }
    #expect(version == 3)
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
    {"type":"Snapshot","session":"3","watermark":0,"target":null,"transcript":[{"type":"User","text":"hi"},{"type":"Assistant","text":"yo"}],"context_tokens":8421,"compaction_threshold":160000,"mode":"normal"}
    """#.data(using: .utf8)!
    let frame = try decoder.decode(ServerFrame.self, from: data)
    guard case let .snapshot(snap) = frame else { Issue.record("not snapshot"); return }
    #expect(snap.session == 3)
    #expect(snap.contextTokens == 8421)
    #expect(snap.transcript == [.user("hi"), .assistant("yo")])
    #expect(snap.mode == .normal)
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

// MARK: - Round-trip

@Test func clientFrameRoundTrips() throws {
    // encode then decode the JSON shape the daemon would accept
    let frame = ClientFrame.openSession(cwd: "/x", resume: .latest)
    let json = try encodeString(frame)
    #expect(json == #"{"cwd":"/x","resume":{"type":"Latest"},"type":"OpenSession"}"#)
}
