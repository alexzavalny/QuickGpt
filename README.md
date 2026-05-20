# QuickGPT

Menu-bar ChatGPT for macOS. Hit ⌥ Space anywhere, ask, get a streaming answer.

[![Latest release](https://img.shields.io/github/v/release/alexzavalny/QuickGpt)](https://github.com/alexzavalny/QuickGpt/releases/latest)

## Features

- Global hotkey (⌥ Space by default) summons a floating overlay over any app
- Streams OpenAI Chat Completions responses token-by-token
- Two modes: **one-shot** (ask, read, dismiss) and **chat** (multi-turn history)
- Markdown rendering for prose, inline code, and fenced code blocks
- Model picker (any Chat Completions model your key supports)
- Custom system prompt
- API key stored in Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`)
- Optional launch at login (`SMAppService`)
- Menu-bar `✦` icon, no Dock icon

## Install

1. Download `QuickGPT-vX.Y.Z.dmg` from [Releases](https://github.com/alexzavalny/QuickGpt/releases/latest).
2. Open the DMG, drag **QuickGPT** to **Applications**.
3. First launch: right-click the app → **Open** → confirm.
   The build is unsigned (no Apple Developer ID), so Gatekeeper blocks a normal double-click. Alternatively:
   ```bash
   xattr -dr com.apple.quarantine /Applications/QuickGPT.app
   ```
4. On first run the **Settings** window opens. Paste your OpenAI API key (`sk-...`) and click **Save**.

## Usage

| Action | Keys |
|---|---|
| Show / hide overlay | ⌥ Space |
| Send message | ↩ |
| Hide overlay | ⎋ |
| Promote one-shot → chat | ↩ on empty input after a reply |
| Open Settings | ✦ menu → Settings |

The hotkey is configurable in Settings.

## Requirements

- macOS 26.0 or later
- OpenAI API key

## Build from source

```bash
brew install xcodegen
xcodegen generate
open QuickGPT.xcodeproj
```

Or CLI:

```bash
xcodebuild -project QuickGPT.xcodeproj -scheme QuickGPT -configuration Release build
```

Run tests:

```bash
xcodebuild -project QuickGPT.xcodeproj -scheme QuickGPT -destination 'platform=macOS' test
```

## Release a new version

```bash
./scripts/build-dmg.sh dev      # local test build → dist/QuickGPT-dev.dmg
./scripts/release.sh v0.2.0     # tag + build + push + GitHub Release with DMG
```

`release.sh` requires `gh` authenticated (`gh auth login`).

## Architecture

See [CLAUDE.md](CLAUDE.md) for an overview: entry-point bridge, panel/SwiftUI interop, streaming SSE pipeline, persistence boundaries.

Short version: `@main QuickGPTApp` (SwiftUI) declares `MenuBarExtra` + `Settings` scenes and adapts an `AppDelegate` that owns `ConversationStore`, `AppSettings`, `WindowManager`, `HotkeyManager`. A custom `NSPanel` hosts SwiftUI content; height changes flow SwiftUI → AppKit via a `PreferenceKey` + `NotificationCenter`. SSE streaming uses `URLSession.bytes(for:).lines` parsed by a pure `SSEParser`.

## Tech

Swift 6 strict concurrency, SwiftUI + AppKit interop, Carbon hotkey API, `SMAppService`, macOS 26 SDK.
