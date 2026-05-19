# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run

Project uses XcodeGen — `QuickGPT.xcodeproj` is generated from `project.yml` and should be regenerated after any source-file add/remove or settings change.

```bash
xcodegen generate          # regenerate Xcode project from project.yml
open QuickGPT.xcodeproj    # build/run target "QuickGPT" in Xcode

# CLI build (target macOS 26+, Swift 6)
xcodebuild -project QuickGPT.xcodeproj -scheme QuickGPT -configuration Debug build

# Run all tests
xcodebuild -project QuickGPT.xcodeproj -scheme QuickGPT -destination 'platform=macOS' test

# Run single test class or method
xcodebuild -project QuickGPT.xcodeproj -scheme QuickGPT -destination 'platform=macOS' \
  -only-testing:QuickGPTTests/ConversationStoreTests test
xcodebuild -project QuickGPT.xcodeproj -scheme QuickGPT -destination 'platform=macOS' \
  -only-testing:QuickGPTTests/SSEParserTests/testParseDoneSentinel test
```

Requires macOS 26.0 SDK, Swift 6.0, `xcodegen` (`brew install xcodegen`). Linked frameworks (declared in `project.yml`): `Carbon.framework`, `ServiceManagement.framework`.

First-run: app auto-opens Settings if no API key in Keychain. Paste `sk-...`, Save.

## Architecture

Menu-bar app (`LSUIElement`-style accessory). Global hotkey ⌥ Space summons floating `NSPanel` overlay; ↩ sends, ⎋ hides. Streams Chat Completions API via SSE.

### Entry point bridge

`@main QuickGPTApp` (SwiftUI `App`) declares two scenes — `MenuBarExtra` (✦ menu) and `Settings` — and adapts an `AppDelegate` via `@NSApplicationDelegateAdaptor`. The delegate is the real owner of app state: `ConversationStore`, `AppSettings`, `WindowManager`, `HotkeyManager`. Read `App/AppDelegate.swift` first when tracing any lifecycle question.

### Activation policy flip

Default policy is `.accessory` (no Dock icon, no main menu). When Settings opens, `AppDelegate.prepareForSettings` flips to `.regular`, then a `willCloseNotification` observer reverts to `.accessory`. Opening Settings programmatically requires a `NotificationCenter` round-trip: `AppDelegate` posts `.openSettingsRequested`, an invisible `SettingsOpener` view receives it and calls SwiftUI's `openSettings` environment action. Don't try to drive Settings from the delegate directly — SwiftUI doesn't expose the action outside a view.

### Panel + SwiftUI interop

`WindowManager` owns one `QuickGPTPanel` (custom `NSPanel`: `.borderless`, `.nonactivatingPanel`, floating level, joins all spaces, `canBecomeKey = true`, `canBecomeMain = false`). SwiftUI content is mounted via `NSHostingView` forced to dark appearance. Panel size: fixed 720pt wide; height grows with content.

Height plumbing is a one-way SwiftUI→AppKit channel:
1. `OverlayView` measures itself with `GeometryReader` + `ViewHeightKey` (`PreferenceKey`).
2. On preference change, posts `Notification.Name.overlayHeightChanged` with height as `object`.
3. `WindowManager` observes that notification and animates `panel.setFrame` (0.18s ease-in-out) keeping the panel screen-centered.

Don't reach for `@Binding`/`@Environment` to thread the size out — it has to cross the SwiftUI/AppKit boundary, hence the notification.

### State: ConversationStore

Single `@Observable @MainActor` source of truth for chat. Two modes:
- `.oneShot` — InputBar on top, `ResponseView` below. Hiding panel clears store.
- `.chat` — `ChatModeHeader` + `ChatHistoryView` + InputBar. Hiding does NOT clear.

Mode transitions live in `InputBar.handleSubmit`: empty ↩ after a reply promotes one-shot → chat without sending; non-empty ↩ after a one-shot reply promotes then sends.

Streaming lifecycle: `startStreaming` → repeated `appendStreamChunk` → `finishStreaming` (commits assistant `Message`) OR `cancelAndStop` (cancels `activeStreamTask`, commits partial with " · stopped" suffix). `apiMessages` is the canonical request payload — prepends system prompt when non-empty.

### SSE streaming

`OpenAIService.stream` returns the spawned `Task` so the caller (InputBar) can stash it in `store.activeStreamTask` for cancellation. Inside: `URLSession.shared.bytes(for:).lines` → `SSEParser.parseChunk` per line. Parser is pure — strips `data: ` prefix, ignores `[DONE]`, decodes `{choices:[{delta:{content:...}}]}`. Callbacks are `@MainActor @Sendable`; service itself is `Sendable`.

Error surfaces (matched on HTTP status / `URLError` code) are human strings appended into the stream content, then `finishStreaming` commits them. There's no separate error state — errors are messages.

### Hotkey

`HotkeyManager` is a thin Carbon wrapper (`RegisterEventHotKey` + `InstallEventHandler`). C-callback recovers the manager via `Unmanaged.fromOpaque` and dispatches `onActivate` to `DispatchQueue.main`. Two `nonisolated(unsafe)` ivars hold the C pointers. Signature `0x51475054` ("QGPT").

Keycode/modifier integers in `AppSettings` use raw constants (`49 = Space`, `2048 = optionKey`) so the settings model doesn't have to import Carbon.

### Persistence boundaries

- **Keychain** (`KeychainService`, generic password, `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`): API key only. Service id is parameterized so tests can isolate.
- **UserDefaults**: `model`, `hotkeyKeyCode`, `hotkeyModifiers`, `launchAtLogin`, `systemPrompt`. Driven by `didSet` on `AppSettings` properties.
- **SMAppService.mainApp**: launch-at-login registration, toggled from `AppSettings.launchAtLogin.didSet`.
- **In-memory only**: messages and chat history. No conversation persistence across launches.

### Markdown rendering

`MarkdownView` (in `Views/ResponseView.swift`) is used by both `ResponseView` and `AssistantBubble`. Splits text on ``` ``` `` fences into prose/code segments; prose uses Swift regex literals for `**bold**` and `` `inline` ``; code segments hand off to `CodeBlockView` (`NSViewRepresentable` wrapping `NSTextView` for proper horizontal scrolling on long code lines that SwiftUI `Text` doesn't give).

## Conventions

- All UI/state types are `@MainActor` isolated. Services (`OpenAIService`) are `Sendable` with `@MainActor @Sendable` callbacks crossing back.
- Swift 6 strict concurrency is on. New code must respect actor isolation — don't reach for `@unchecked Sendable` without a reason; the existing `nonisolated(unsafe)` cases are deliberate (Carbon C pointers).
- Deployment target is macOS 26.0 — `@Observable`, `onKeyPress`, regex literals, `SMAppService` are all fair game.
- Project file is generated. Edits to `.xcodeproj` are lost on next `xcodegen generate`. Add files by dropping them under `QuickGPT/` (sources are picked up by path) and regenerating.
