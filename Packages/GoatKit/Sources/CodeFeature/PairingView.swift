#if os(iOS)
import AVFoundation
import GoatKeychain
import GoatSession
import GoatTransport
import SwiftUI

@MainActor
@Observable
final class PairingModel {
    enum Step: Equatable {
        case scanning
        case cameraDenied
        case manualEntry
        case needsAddress(PairPayload)
        case fingerprintMismatch(expected: String, presented: String)
        case enrolling
        case failed(String)
    }

    var step: Step = .manualEntry
    var manualHost = ""
    var manualPort = ""
    var manualCode = ""
    var manualFingerprint = ""

    private let service: PairingService
    let onPaired: (DaemonIdentity) -> Void

    init(service: PairingService, onPaired: @escaping (DaemonIdentity) -> Void) {
        self.service = service
        self.onPaired = onPaired
    }

    func begin(_ method: PairingMethod) {
        switch method {
        case .scan: chooseScan()
        case .manual: step = .manualEntry
        }
    }

    func chooseScan() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            step = .scanning
        case .notDetermined:
            Task {
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                step = granted ? .scanning : .cameraDenied
            }
        default:
            step = .cameraDenied
        }
    }

    func handleScan(_ raw: String) {
        guard step == .scanning, let payload = PairPayload.parse(raw) else { return }
        handleParsed(payload)
    }

    func submitManualAddress(_ payload: PairPayload) {
        guard let port = Int(manualPort), (1...65535).contains(port), !manualHost.isEmpty else { return }
        enroll(payload: payload, address: HostAddress(host: manualHost, port: port))
    }

    func submitManualEntry() {
        if let payload = PairPayload.parse(manualCode.trimmingCharacters(in: .whitespacesAndNewlines)) {
            handleParsed(payload)
            return
        }
        let code = manualCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let fingerprint = manualFingerprint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty, !fingerprint.isEmpty,
              let port = Int(manualPort), (1...65535).contains(port), !manualHost.isEmpty
        else { return }
        let payload = PairPayload(code: code, fingerprint: fingerprint, address: nil)
        enroll(payload: payload, address: HostAddress(host: manualHost, port: port))
    }

    private func handleParsed(_ payload: PairPayload) {
        if let address = payload.address, let host = HostAddress(address) {
            enroll(payload: payload, address: host)
        } else {
            step = .needsAddress(payload)
        }
    }

    private func enroll(payload: PairPayload, address: HostAddress) {
        step = .enrolling
        Task {
            do {
                let identity = try await service.pair(payload: payload, address: address, label: address.host)
                onPaired(identity)
            } catch let PairingError.fingerprintMismatch(expected, presented) {
                step = .fingerprintMismatch(expected: expected, presented: presented)
            } catch let error as PairingError {
                step = .failed(message(for: error))
            } catch {
                step = .failed("페어링에 실패했습니다")
            }
        }
    }

    private func message(for error: PairingError) -> String {
        switch error {
        case .codeRejected: "코드가 만료되었거나 유효하지 않습니다"
        case .badCSR: "인증서 요청 생성에 실패했습니다"
        case .enrollFailed: "데몬 등록에 실패했습니다"
        case .unreachable: "데몬에 연결할 수 없습니다"
        case .malformedResponse: "데몬 응답을 해석할 수 없습니다"
        case .fingerprintMismatch: "서버 인증서가 일치하지 않습니다"
        }
    }
}

public struct PairingView: View {
    @State private var model: PairingModel
    private let method: PairingMethod
    @Environment(\.dismiss) private var dismiss

    public init(method: PairingMethod, service: PairingService, onPaired: @escaping (DaemonIdentity) -> Void) {
        self.method = method
        _model = State(initialValue: PairingModel(service: service, onPaired: onPaired))
    }

    public var body: some View {
        NavigationStack {
            content
                .navigationTitle("기기 페어링")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("취소") { dismiss() }
                    }
                }
        }
        .onAppear { model.begin(method) }
    }

    @ViewBuilder private var content: some View {
        switch model.step {
        case .scanning:
            ScannerScreen { model.handleScan($0) }
        case .cameraDenied:
            CameraDeniedScreen(onManual: { model.step = .manualEntry })
        case .manualEntry:
            ManualEntryScreen(model: model)
        case let .needsAddress(payload):
            ManualAddressScreen(model: model, payload: payload)
        case let .fingerprintMismatch(expected, presented):
            FingerprintMismatchScreen(expected: expected, presented: presented) { dismiss() }
        case .enrolling:
            VStack(spacing: 12) { ProgressView(); Text("기기 인증 중…").foregroundStyle(.secondary) }
        case let .failed(message):
            ContentUnavailableView {
                Label("페어링 실패", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("다시 시도") { model.step = .manualEntry }
            }
        }
    }
}

struct MethodButton: View {
    let title: LocalizedStringKey
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
    }
}

private struct ScannerScreen: View {
    let onScan: (String) -> Void

    var body: some View {
        ZStack {
            QRScannerView(onScan: onScan).ignoresSafeArea()
            VStack {
                Spacer()
                Text("QR을 비추세요")
                    .font(.callout)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                    .padding(.bottom, 60)
            }
        }
    }
}

private struct CameraDeniedScreen: View {
    let onManual: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("카메라 권한 필요", systemImage: "camera")
        } description: {
            Text("QR 스캔을 위해 카메라 접근이 필요합니다")
        } actions: {
            Button("설정 열기") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("직접 입력", action: onManual)
        }
    }
}

private struct ManualEntryScreen: View {
    @Bindable var model: PairingModel

    private var pasted: PairPayload? {
        PairPayload.parse(model.manualCode.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    var body: some View {
        Form {
            Section {
                TextField("코드 또는 goat-pair: 링크", text: $model.manualCode, axis: .vertical)
                    .lineLimit(1...3)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            } header: {
                Text("페어링 코드")
            } footer: {
                Text("호스트의 QR 또는 출력 값을 붙여넣거나 입력하세요")
            }

            if pasted == nil {
                Section("서버 지문") {
                    TextField("fingerprint", text: $model.manualFingerprint, axis: .vertical)
                        .lineLimit(1...2)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .font(.callout.monospaced())
                }
                Section("데몬 주소") {
                    TextField("호스트", text: $model.manualHost).autocorrectionDisabled().textInputAutocapitalization(.never)
                    TextField("포트", text: $model.manualPort).keyboardType(.numberPad)
                }
            }

            Button("연결") { model.submitManualEntry() }
                .disabled(!canSubmit)
        }
    }

    private var canSubmit: Bool {
        if pasted != nil { return true }
        return !model.manualCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !model.manualFingerprint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !model.manualHost.isEmpty
            && Int(model.manualPort).map { (1...65535).contains($0) } == true
    }
}

private struct ManualAddressScreen: View {
    @Bindable var model: PairingModel
    let payload: PairPayload

    var body: some View {
        Form {
            Section("데몬 주소") {
                TextField("호스트", text: $model.manualHost).autocorrectionDisabled()
                TextField("포트", text: $model.manualPort).keyboardType(.numberPad)
            }
            Button("연결") { model.submitManualAddress(payload) }
                .disabled(model.manualHost.isEmpty || model.manualPort.isEmpty)
        }
    }
}

private struct FingerprintMismatchScreen: View {
    let expected: String
    let presented: String
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "shield.slash.fill").font(.largeTitle).foregroundStyle(.red)
            Text("보안 경고").font(.title3.weight(.bold))
            Text("중간자 공격 가능성이 있습니다. 서버 인증서가 QR과 일치하지 않습니다.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 4) {
                Text("기대: \(expected)").font(.caption2.monospaced())
                Text("제시: \(presented)").font(.caption2.monospaced())
            }
            Button("취소", role: .destructive, action: onCancel)
                .buttonStyle(.borderedProminent)
        }
        .padding(24)
    }
}

#endif
