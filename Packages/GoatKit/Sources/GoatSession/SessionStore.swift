import Foundation
import GoatProtocol
import GoatTransport

@MainActor
@Observable
public final class SessionStore {
    public let session: SessionId
    public private(set) var state = SessionState()
    public private(set) var needsResync = false

    private let connection: DaemonConnection
    private var reducer = SessionReducer()
    private var correlationToTask: [UInt64: TaskId] = [:]
    private var correlationCounter: UInt64 = 0
    private var pump: Task<Void, Never>?

    public init(session: SessionId, connection: DaemonConnection) {
        self.session = session
        self.connection = connection
    }

    public func ingest(_ frame: ServerFrame) {
        switch frame {
        case let .snapshot(snapshot) where snapshot.session == session:
            reducer.applySnapshot(snapshot)
            needsResync = false
            state = reducer.state
        case let .event(eventSession, seq, event) where eventSession == session:
            switch reducer.apply(seq: seq, event: event) {
            case .needsResync:
                needsResync = true
            case .applied, .ignored:
                break
            }
            state = reducer.state
        case let .presence(presenceSession, clients) where presenceSession == session:
            reducer.setPresence(clients)
            state = reducer.state
        case let .correlationAssigned(corrSession, correlation, task) where corrSession == session:
            correlationToTask[correlation] = task
        default:
            break
        }
    }

    public func send(_ text: String) async {
        correlationCounter += 1
        let op = Op.submitMessage(id: 0, text: text)
        try? await connection.send(.submit(session: session, correlation: correlationCounter, op: op))
    }

    public func interrupt() async {
        guard let task = activeTask else { return }
        try? await connection.send(.control(session: session, op: .interrupt(id: task)))
    }

    public func answer(_ answers: [String]) async {
        guard let ask = state.ask else { return }
        try? await connection.send(.control(session: session, op: .answer(id: ask.taskId, call: ask.call, answers: answers)))
    }

    public func resolvePlan(_ decision: PlanDecision) async {
        guard let plan = state.plan else { return }
        try? await connection.send(.control(session: session, op: .resolvePlan(id: plan.taskId, call: plan.call, decision: decision)))
    }

    public func dequeue(_ id: TaskId) async {
        try? await connection.send(.control(session: session, op: .dequeueMessage(id: id)))
    }

    public func setMode(_ mode: Mode) async {
        try? await connection.send(.control(session: session, op: .setMode(mode: mode)))
    }

    public func resync() async {
        try? await connection.send(.attach(session: session))
    }

    private var activeTask: TaskId? {
        correlationToTask.values.max(by: { $0.rawValue < $1.rawValue })
    }
}
