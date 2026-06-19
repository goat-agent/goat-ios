# AGENTS.md — goat-ios

goat-ios is the native SwiftUI client for **goat-code**: an iOS app that pairs with a
machine's `goatd` daemon over mTLS and drives coding-agent sessions remotely. This file
is the single source of truth for agents working in this repo; `CLAUDE.md` imports it.

## Commands

| Command | Purpose |
|---------|---------|
| `cd Packages/GoatKit && swift build` | Build all library targets (fast feedback loop) |
| `cd Packages/GoatKit && swift test` | Run unit tests (protocol, crypto, reducer) |
| `xcodebuild -project GoatIOS.xcodeproj -scheme GoatIOS -destination 'id=<device-udid>' -allowProvisioningUpdates DEVELOPMENT_TEAM=<team-id> CODE_SIGN_STYLE=Automatic build` | Build the app for a real device |
| `xcrun devicectl device install app --device <udid> <path>/GoatIOS.app` | Install on a connected device |
| `xcrun devicectl device process launch --terminate-existing --device <udid> kr.jmo.goat` | Launch (device must be unlocked) |
| `xcrun xctrace list devices` | List connected devices / simulators |
| `xcodegen generate` | Regenerate `GoatIOS.xcodeproj` from `project.yml` |

Most work lives in the `GoatKit` Swift package — `swift build`/`swift test` there is the
primary loop and runs without Xcode. The `xcodebuild` path is only for on-device verification.
Before calling a change done, `swift build` and `swift test` must pass with no new warnings.

The project file is generated: edit `project.yml`, not `GoatIOS.xcodeproj`. App sources live
in `App/`; everything else is a `GoatKit` target under `Packages/GoatKit/Sources/`.

## Package layout

`GoatKit` is a local SwiftPM package of focused targets, layered bottom-up (each depends only
on those above it in this list):

**Foundation**
- `GoatProtocol` — wire contract mirrored from the daemon (`Op`, `Event`/`SessionEvent`, `ServerFrame`/`ClientFrame`, id types). Internally-tagged JSON with a `"type"` discriminator; id fields serialize as **strings**. Decoders absorb unknown variants as `.unknown` rather than failing. Leaf, no UIKit. The Rust source of truth is `../goat-code/docs/protocol/*.schema.json`.
- `GoatCrypto` — device keypair generation (Secure Enclave), CSR building (`X509`), certificate parsing, SHA-256 fingerprints.
- `GoatKeychain` — credential persistence (`DeviceCredential`, `DaemonIdentity`) in the keychain access group; the `CredentialStore` protocol and its keychain implementation.
- `GoatDesign` — the design system. **All spacing, radius, color, font, and metric values come from here** (`GoatSpacing`, `GoatRadius`, `GoatColor`, `GoatFont`, `GoatMetrics`, `GoatSurface`) plus surface modifiers (`goatCardSurface`, `goatChip`, `goatInlineCode`, `goatFloatingSurface`).

**Transport / state**
- `GoatTransport` — `DaemonConnection` (mTLS WebSocket to `/ws`), `PairingService` (`/pair` HTTP enrollment, server cert pinned by QR fingerprint), `PinningDelegate`, `PairPayload`.
- `GoatSession` — observable app state. `AppModel` (paired daemons, selection) → `DaemonStore` (one connection, `ConnectionState`, session list, directory) → `SessionStore` (one session) → `SessionReducer` (pure `SessionEvent` → `SessionState`/`[ChatRow]` fold). This is where protocol events become rendered rows.

**Features**
- `FeatureKit` — the `AppFeature` protocol and `RootTabView` shell that composes features into tabs.
- `CodeFeature` — the coding surface: session list, directory browser, chat transcript, composer, pairing, ask/plan sheets. The bulk of the UI.
- `SettingsFeature` — paired-daemon management and app info.

The app target (`App/GoatApp.swift`) wires the features into `RootTabView` and owns the
top-level pairing sheet.

## Rules

- **No comments.** Write none of any kind — no `//`, `///`, `//!`, or block comments (the one exception is the `// swift-tools-version:` directive Package.swift requires). Convey intent through names and structure.
- **Design tokens only.** Never hardcode spacing, radius, color, font, or sizing literals in views. Use `GoatSpacing`/`GoatRadius`/`GoatColor`/`GoatFont`/`GoatMetrics`. If a value is missing, add a named token to `GoatDesign` rather than inlining a number.
- **Swift 6, strict concurrency.** `SWIFT_STRICT_CONCURRENCY: complete`. UI state types are `@MainActor @Observable`; cross-actor models are `Sendable`. Keep it clean under the existing warning set (only the pre-existing `PinningDelegate` Sendable note remains).
- **iOS 17 deployment, iOS 26 (`glassEffect`) gated** behind `#available`. iOS-only views sit behind `#if os(iOS)`; `GoatKit` also builds for macOS, so don't import UIKit in shared targets.
- **The reducer is pure.** `SessionReducer` maps events to state with no I/O. Side effects (sending ops, attaching) live in `SessionStore`/`DaemonStore`. Render-only views read `SessionState`; they don't reach into transport.
- **Native navigation.** Hide the tab bar on pushed detail with `.toolbar(.hidden, for: .tabBar)` on the destination, with the `NavigationStack` inside the `TabView` — don't roll custom show/hide.

## Protocol

The daemon's wire types are the contract; `GoatProtocol` mirrors them. When the daemon protocol
changes, the generated schemas in `../goat-code/docs/protocol/` (`event.schema.json`,
`server-frame.schema.json`, `client-frame.schema.json`, `op.schema.json`) are the reference —
diff them to see exactly which frames/fields moved. Decode defensively: unknown enum variants
must fall through to `.unknown`, never throw. iOS may intentionally ignore events for unbuilt
features (login, skills, thread lists) — leaving them as `.unknown` is fine; don't invent UI for them.

## Testing

`GoatKit` tests are pure and run anywhere: protocol round-trips (`GoatProtocolTests`),
fingerprinting (`GoatCryptoTests`), and the event fold (`SessionReducerTests`). Test the reducer
and protocol coding, not the SwiftUI views. One crypto test that inserts a Secure-Enclave key is
a *known issue* off-device (missing entitlement on CI hosts) and is expected to be skipped, not
fixed. The full app is verified by building and installing on a real device.

When a target grows conventions of its own, add a nested `AGENTS.md` beside its `Sources`; the
closest file wins.
