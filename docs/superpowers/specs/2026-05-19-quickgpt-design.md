# QuickGPT — Design Spec
**Date:** 2026-05-19  
**Platform:** macOS 26 (Tahoe) only  
**Stack:** SwiftUI + AppKit hybrid

---

## Overview

A minimal floating macOS overlay that lets you query OpenAI via a global hotkey. Starts as a one-shot Spotlight-style prompt; pressing Enter on a completed response promotes it to a persistent chat session.

---

## Architecture

```
QuickGPT.app
├── App entry (@main, NSApplicationDelegate)
├── HotkeyManager        — Carbon RegisterEventHotKey, calls show/hide
├── WindowManager        — owns the NSPanel, controls show/hide/level
├── OverlayView          — SwiftUI root, GlassEffectContainer wrapper
│   ├── InputBar         — prompt text field, always at top
│   ├── ResponseView     — scrollable, grows downward, markdown-rendered
│   └── ChatHistoryView  — shown only in chat mode (multiple exchanges)
├── ConversationStore    — @Observable, holds messages, mode (oneshot/chat)
├── OpenAIService        — URLSession streaming (SSE), async/await
├── AppSettings          — @AppStorage properties (model, hotkey, startup)
└── KeychainService      — SecItem wrappers for API key storage
```

### Window

- `NSPanel` subclass, level `.floating`, `styleMask` includes `.nonactivatingPanel` + `.borderless`
- Overrides `canBecomeKey = true` so text field receives keyboard input
- Centered on screen at all times
- Width: **720pt**, height: dynamic (min ~64pt, expands with response content)
- No Dock icon — `LSUIElement = YES` in Info.plist

### Global Hotkey

- Carbon `RegisterEventHotKey` — no Accessibility permission required
- Default: `⌥ Space`
- On trigger: hidden → show + focus input field; visible → hide

---

## Interaction Flow

### One-shot mode (default)

1. `⌥ Space` → window appears centered, input focused and empty
2. User types prompt, presses `↩`
3. Input locked, streaming begins (subtle pulse animation)
4. Response streams in below input, window grows vertically
5. Hint bar shows: `↩ continue chat` · `⎋ close`

**From completed one-shot:**
- `⎋` → window hides, history cleared
- `⌥ Space` again → window hides
- `↩` → **promotes to chat mode** (input clears, history becomes visible, conversation continues with full context)

### Chat mode

- All messages sent to API on each request (full history as context)
- "Chat" mode badge visible top-left, "Clear ×" button top-right
- `⎋` hides window but **preserves** session history
- `⌥ Space` re-opens same session
- Starting fresh: press "Clear ×" or quit and reopen

---

## UI Design

### Glass treatment (macOS 26)

- `GlassEffectContainer` / `.glassEffect()` SwiftUI modifiers
- `NSVisualEffectView` underneath with `.material(.hudWindow)` as compositor hint
- Top specular highlight (1px linear gradient white → transparent)
- `backdrop-filter: blur(40px) saturate(180%)` equivalent via system material
- Border: `rgba(255,255,255,0.20)`, top edge `0.30`
- Shadow: multi-layer (24px ambient + 4px contact)

### Input bar

- App icon (✦ gradient) · text field (SF Pro 15pt) · hint label right-aligned
- No border on the text field itself — glass container provides the frame
- Cursor: blue-tinted (`rgba(120,180,255,0.9)`)
- Placeholder: "Ask anything…"

### Response area

- Separated from input by a full-width glass divider (gradient, not solid)
- SF Pro 14pt, line-height 1.65, `rgba(255,255,255,0.78)`
- Markdown: bold, italic, inline code, fenced code blocks
- Code blocks: dark inset panel (`rgba(0,0,0,0.30)`), SF Mono 12pt, copy button on hover
- Bottom hint bar: `↩ continue chat` · `⎋ close` (disappears in chat mode)

### Chat mode additions

- User bubbles: right-aligned, blue-tinted glass pill
- AI bubbles: left-aligned, subtle glass
- Scrollable history above input
- Input pinned at bottom with divider
- "Chat" badge + "Clear ×" in header row

### Colors

| Token | Value |
|---|---|
| Background (glass) | `rgba(255,255,255,0.07–0.14)` gradient |
| Primary text | `rgba(255,255,255,0.90)` |
| Secondary text | `rgba(255,255,255,0.78)` |
| Hint text | `rgba(255,255,255,0.22)` |
| User bubble | `rgba(100,160,255,0.22)` |
| Accent | `rgba(120,180,255,0.9)` |

---

## Settings

Accessible via menu bar icon (right-click) or `⌘,` when window focused.  
SwiftUI `Settings` scene. No Dock icon.

| Setting | Control | Storage | Default |
|---|---|---|---|
| API Key | `SecureField` | Keychain | — |
| Model | `Picker` | `UserDefaults` | `gpt-4o` |
| Hotkey | Shortcut recorder | `UserDefaults` | `⌥ Space` |
| Launch at login | `Toggle` → `SMAppService` | `UserDefaults` | off |
| System prompt | `TextEditor` (optional) | `UserDefaults` | empty |

**API key** stored in Keychain via `SecItemAdd`/`SecItemCopyMatching`. Never in `UserDefaults` or plaintext.

**First launch** — if no API key set, settings sheet opens automatically before the main window is usable.

### Menu bar

`MenuBarExtra` with ✦ icon. Menu items: Show/Hide · Settings · Quit.

---

## OpenAI Integration

**Endpoint:** `POST https://api.openai.com/v1/chat/completions`  
**Streaming:** `stream: true` via `URLSession.AsyncBytes`, SSE line-by-line  
**Auth:** `Authorization: Bearer <keychain-value>`

`ConversationStore` holds `[Message]` (role + content string).  
- One-shot: sends `[{role:"user", content: prompt}]`  
- Chat: sends full history on each request

Response chunks: decode `data: {...}` → extract `choices[0].delta.content` → append to `@Published` string → SwiftUI re-renders.

**Cancel:** `⎋` during streaming calls `Task.cancel()`, shows partial text with " · stopped" suffix appended.

### Error handling

| Condition | In-window message |
|---|---|
| No API key | "Add your API key in Settings ⌘," |
| Network offline | "No connection" |
| HTTP 401 | "Invalid API key — check Settings" |
| HTTP 429 | "Rate limited — try again shortly" |
| Any other | "Something went wrong · Retry ↩" |

Errors shown inline in response area, replacing response content.  
Retry `↩` re-sends same prompt.

---

## Markdown Rendering

Parsed via `AttributedString` with custom pass:
- `**bold**` → `.bold` trait
- `*italic*` → `.italic` trait  
- `` `code` `` → SF Mono, inset background
- ` ```block``` ` → `NSTextView` subclass, dark panel, copy-on-hover button

Rendered via SwiftUI `Text` for inline, `NSViewRepresentable` wrapping `NSTextView` for code blocks.

---

## Project Structure

```
QuickGPT/
├── QuickGPT.xcodeproj
├── QuickGPT/
│   ├── App/
│   │   ├── QuickGPTApp.swift        (@main, MenuBarExtra, Settings scene)
│   │   └── AppDelegate.swift        (NSApplicationDelegate, lifecycle)
│   ├── Window/
│   │   ├── QuickGPTPanel.swift      (NSPanel subclass)
│   │   └── WindowManager.swift      (show/hide/center logic)
│   ├── Hotkey/
│   │   └── HotkeyManager.swift      (Carbon RegisterEventHotKey)
│   ├── Views/
│   │   ├── OverlayView.swift        (root SwiftUI, GlassEffectContainer)
│   │   ├── InputBar.swift
│   │   ├── ResponseView.swift       (streaming text + markdown)
│   │   ├── ChatHistoryView.swift
│   │   ├── CodeBlockView.swift      (NSTextView wrapper)
│   │   └── SettingsView.swift
│   ├── Services/
│   │   ├── OpenAIService.swift      (URLSession SSE streaming)
│   │   └── KeychainService.swift    (SecItem wrappers)
│   ├── Models/
│   │   ├── ConversationStore.swift  (@Observable)
│   │   ├── Message.swift
│   │   └── AppSettings.swift       (@AppStorage properties)
│   └── Resources/
│       └── Info.plist               (LSUIElement = YES)
```

---

## Out of Scope

- Conversation history persistence across app restarts (v1: in-memory only)
- Image/vision inputs
- Multiple concurrent conversations
- Custom OpenAI base URL (v1: api.openai.com only)
