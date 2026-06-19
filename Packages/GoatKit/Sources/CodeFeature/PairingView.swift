#if os(iOS)
import AVFoundation
import GoatDesign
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
        case form
        case enrolling
        case fingerprintMismatch(expected: String, presented: String)
    }

    var step: Step
    private let initialMethod: PairingMethod

    var code = ""
    var fingerprint = ""
    var host = ""
    var port = ""

    var errorMessage: String?

    private let service: PairingService
    let onPaired: (DaemonIdentity) -> Void

    init(method: PairingMethod, service: PairingService, onPaired: @escaping (DaemonIdentity) -> Void) {
        self.initialMethod = method
        self.service = service
        self.onPaired = onPaired
        self.step = method == .scan ? .scanning : .form
    }

    func onAppear() {
        if initialMethod == .scan { requestCameraThenScan() }
    }

    func requestCameraThenScan() {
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
        apply(payload)
        if hostAddress != nil {
            submit()
        } else {
            errorMessage = nil
            step = .form
        }
    }

    func ingestPastedCode() {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let payload = PairPayload.parse(trimmed) else { return }
        apply(payload)
    }

    var canSubmit: Bool {
        !code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !fingerprint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && hostAddress != nil
    }

    func submit() {
        ingestPastedCode()
        guard
            let address = hostAddress,
            case let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines), !trimmedCode.isEmpty,
            case let trimmedFingerprint = fingerprint.trimmingCharacters(in: .whitespacesAndNewlines), !trimmedFingerprint.isEmpty
        else { return }

        let payload = PairPayload(code: trimmedCode, fingerprint: trimmedFingerprint, address: nil)
        errorMessage = nil
        step = .enrolling
        Task {
            do {
                let identity = try await service.pair(payload: payload, address: address, label: address.host)
                onPaired(identity)
            } catch let PairingError.fingerprintMismatch(expected, presented) {
                step = .fingerprintMismatch(expected: expected, presented: presented)
            } catch let error as PairingError {
                fail(message(for: error))
            } catch {
                fail("페어링에 실패했습니다")
            }
        }
    }

    private func fail(_ message: String) {
        errorMessage = message
        step = .form
    }

    private var hostAddress: HostAddress? {
        let trimmedHost = host.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedHost.isEmpty, let portValue = Int(port), (1...65535).contains(portValue) else { return nil }
        return HostAddress(host: trimmedHost, port: portValue)
    }

    private func apply(_ payload: PairPayload) {
        code = payload.code
        fingerprint = payload.fingerprint
        if let address = payload.address, let parsed = HostAddress(address) {
            host = parsed.host
            port = String(parsed.port)
        }
    }

    private func message(for error: PairingError) -> String {
        switch error {
        case .codeRejected: "코드가 만료되었거나 유효하지 않습니다"
        case .badCSR: "인증서 요청 생성에 실패했습니다"
        case .enrollFailed: "데몬 등록에 실패했습니다"
        case .unreachable: "데몬에 연결할 수 없습니다. 호스트와 포트를 확인하세요"
        case .malformedResponse: "데몬 응답을 해석할 수 없습니다"
        case .fingerprintMismatch: "서버 인증서가 일치하지 않습니다"
        }
    }
}

public struct PairingView: View {
    @State private var model: PairingModel
    @Environment(\.dismiss) private var dismiss

    public init(method: PairingMethod, service: PairingService, onPaired: @escaping (DaemonIdentity) -> Void) {
        _model = State(initialValue: PairingModel(method: method, service: service, onPaired: onPaired))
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
                    if model.step == .form {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button { model.requestCameraThenScan() } label: {
                                Image(systemName: "qrcode.viewfinder")
                            }
                            .accessibilityLabel("QR 스캔")
                        }
                    }
                }
        }
        .onAppear { model.onAppear() }
    }

    @ViewBuilder private var content: some View {
        switch model.step {
        case .scanning:
            ScannerScreen { model.handleScan($0) }
        case .cameraDenied:
            CameraDeniedScreen(onManual: { model.step = .form })
        case .form:
            PairingFormScreen(model: model)
        case .enrolling:
            VStack(spacing: GoatSpacing.lg) {
                ProgressView()
                Text("기기 인증 중…").foregroundStyle(.secondary)
            }
        case let .fingerprintMismatch(expected, presented):
            FingerprintMismatchScreen(expected: expected, presented: presented) { dismiss() }
        }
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
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: GoatRadius.card))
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

private struct PairingFormScreen: View {
    @Bindable var model: PairingModel
    @FocusState private var focused: Field?

    private enum Field: Hashable { case code, fingerprint, host, port }

    var body: some View {
        Form {
            if let error = model.errorMessage {
                Section {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(GoatFont.caption)
                        .foregroundStyle(GoatColor.danger)
                }
            }

            Section {
                TextField("코드 또는 goat-pair: 링크", text: $model.code, axis: .vertical)
                    .lineLimit(1...3)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .focused($focused, equals: .code)
                    .onChange(of: model.code) { model.ingestPastedCode() }
            } header: {
                Text("페어링 코드")
            } footer: {
                Text("호스트의 QR을 스캔하거나 출력된 goat-pair 링크를 붙여넣으세요")
            }

            Section("서버 지문") {
                TextField("fingerprint", text: $model.fingerprint, axis: .vertical)
                    .lineLimit(1...2)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .font(GoatFont.code)
                    .focused($focused, equals: .fingerprint)
            }

            Section("데몬 주소") {
                TextField("호스트", text: $model.host)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                    .focused($focused, equals: .host)
                TextField("포트", text: $model.port)
                    .keyboardType(.numberPad)
                    .focused($focused, equals: .port)
            }

            Section {
                Button {
                    focused = nil
                    model.submit()
                } label: {
                    Text("연결").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!model.canSubmit)
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }
}

private struct FingerprintMismatchScreen: View {
    let expected: String
    let presented: String
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: GoatSpacing.xl) {
            Image(systemName: "shield.slash.fill")
                .font(.largeTitle)
                .foregroundStyle(GoatColor.danger)
            Text("보안 경고").font(.title3.weight(.bold))
            Text("중간자 공격 가능성이 있습니다. 서버 인증서가 QR과 일치하지 않습니다.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: GoatSpacing.xs) {
                Text("기대: \(expected)").font(GoatFont.code)
                Text("제시: \(presented)").font(GoatFont.code)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(GoatSpacing.lg)
            .goatCardSurface()
            Button("취소", role: .destructive, action: onCancel)
                .buttonStyle(.borderedProminent)
        }
        .padding(GoatSpacing.xxl)
    }
}

#endif
