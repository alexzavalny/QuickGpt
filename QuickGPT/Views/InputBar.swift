// QuickGPT/Views/InputBar.swift
import SwiftUI

private struct PromptPickerItem: Identifiable, Hashable {
    var id: UUID?
    var name: String
    var prompt: String
}

struct InputBar: View {
    var store: ConversationStore
    var settings: AppSettings
    var onHide: () -> Void

    @State private var text = ""
    @State private var activePromptID: UUID?
    @State private var promptPickerSelection = 0
    @State private var pickerQuery: String? = nil
    @State private var keyMonitor: Any?
    @FocusState private var isFocused: Bool
    private let openAI = OpenAIService()

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.47, green: 0.71, blue: 1.0),
                                     Color(red: 0.63, green: 0.39, blue: 1.0)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Text("✦").font(.system(size: 12)).foregroundStyle(.white)
            }
            .frame(width: 22, height: 22)

            VStack(alignment: .leading, spacing: 6) {
                if let activePrompt {
                    PromptTag(name: activePrompt.name) {
                        activePromptID = nil
                    }
                }

                ZStack(alignment: .topLeading) {
                    ZStack(alignment: .leading) {
                        if text.isEmpty {
                            Text("Ask anything…")
                                .font(.system(size: 15))
                                .foregroundStyle(Color.white.opacity(0.55))
                                .allowsHitTesting(false)
                        }

                        TextField("", text: $text)
                            .textFieldStyle(.plain)
                            .font(.system(size: 15))
                            .foregroundStyle(store.isStreaming ? Color.white.opacity(0.55) : Color.white.opacity(0.95))
                            .tint(Color(red: 0.47, green: 0.71, blue: 1.0))
                            .focused($isFocused)
                            .disabled(store.isStreaming)
                            .onSubmit { handleSubmit() }
                            .onChange(of: pickerQuery) { _, _ in
                                promptPickerSelection = 0
                            }
                    }

                    if isPromptPickerActive {
                        PromptPicker(
                            items: promptPickerItems,
                            selection: promptPickerSelection,
                            onSelect: { item in
                                activePromptID = item.id
                                pickerQuery = nil
                            }
                        )
                        .padding(.top, 26)
                    }
                }
            }

            if store.isStreaming {
                LoadingDots()
            } else {
                HintBar(store: store, hasInput: !text.isEmpty)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .onAppear {
            isFocused = true
            installKeyMonitor()
        }
        .onDisappear { removeKeyMonitor() }
        .onChange(of: store.isStreaming) { _, isStreaming in
            if !isStreaming { isFocused = true }
        }
    }

    private func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard isFocused, !store.isStreaming else { return event }
            if event.modifierFlags.contains(.command) { return event }

            let chars = event.charactersIgnoringModifiers ?? ""

            if var query = pickerQuery {
                switch event.keyCode {
                case 51: // backspace
                    if query.isEmpty {
                        pickerQuery = nil
                    } else {
                        query.removeLast()
                        pickerQuery = query
                    }
                    return nil
                case 53: // escape
                    pickerQuery = nil
                    return nil
                case 36, 76: // return / numpad enter
                    selectPromptFromPicker()
                    return nil
                case 125: // down arrow
                    movePromptPickerSelection(delta: 1)
                    return nil
                case 126: // up arrow
                    movePromptPickerSelection(delta: -1)
                    return nil
                default:
                    if chars.count == 1,
                       let scalar = chars.unicodeScalars.first,
                       scalar.value >= 0x20, scalar.value < 0x7F {
                        query.append(chars)
                        pickerQuery = query
                    }
                    return nil
                }
            }

            if chars == "/" && text.isEmpty {
                pickerQuery = ""
                return nil
            }

            if event.keyCode == 51 && text.isEmpty && activePromptID != nil {
                activePromptID = nil
                return nil
            }

            return event
        }
    }

    private func removeKeyMonitor() {
        if let m = keyMonitor {
            NSEvent.removeMonitor(m)
            keyMonitor = nil
        }
    }

    private var activePrompt: PromptTemplate? {
        guard let activePromptID else { return nil }
        return settings.promptLibrary.first(where: { $0.id == activePromptID })
    }

    private var isPromptPickerActive: Bool {
        !store.isStreaming && pickerQuery != nil
    }

    private var promptPickerQuery: String {
        (pickerQuery ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var promptPickerItems: [PromptPickerItem] {
        let query = promptPickerQuery.lowercased()

        var items: [PromptPickerItem] = []
        let includeDefault = query.isEmpty || "default".contains(query)
        if includeDefault {
            items.append(PromptPickerItem(id: nil, name: "Default", prompt: settings.systemPrompt))
        }

        for prompt in settings.promptLibrary {
            let name = prompt.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { continue }
            if query.isEmpty || name.lowercased().contains(query) {
                items.append(PromptPickerItem(id: prompt.id, name: name, prompt: prompt.prompt))
            }
        }

        return items
    }

    private func movePromptPickerSelection(delta: Int) {
        guard !promptPickerItems.isEmpty else {
            promptPickerSelection = 0
            return
        }
        let count = promptPickerItems.count
        promptPickerSelection = (promptPickerSelection + delta + count) % count
    }

    private func selectPromptFromPicker() {
        guard !promptPickerItems.isEmpty else { return }
        let clampedIndex = min(max(promptPickerSelection, 0), promptPickerItems.count - 1)
        let selected = promptPickerItems[clampedIndex]
        activePromptID = selected.id
        pickerQuery = nil
    }

    private func handleSubmit() {
        if isPromptPickerActive {
            selectPromptFromPicker()
            return
        }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            // Empty enter after a completed response → promote to chat
            if store.messages.contains(where: { $0.role == .assistant }) && store.mode == .oneShot {
                store.promoteToChat()
            }
            return
        }
        // Non-empty enter after completed one-shot response → promote to chat then send
        if store.mode == .oneShot && store.messages.contains(where: { $0.role == .assistant }) {
            store.promoteToChat()
        }
        send(trimmed)
    }

    private func send(_ content: String) {
        guard settings.hasAPIKey else {
            store.addUserMessage(content)
            store.startStreaming()
            store.appendStreamChunk("Add your API key in Settings ⌘,")
            store.finishStreaming()
            return
        }
        text = ""
        store.systemPrompt = combinedSystemPrompt()
        store.addUserMessage(content)
        store.startStreaming()
        let messages = store.apiMessages
        store.activeStreamTask = openAI.stream(
            apiKey: settings.apiKey,
            model: settings.model,
            messages: messages,
            onChunk: { [weak store] chunk in store?.appendStreamChunk(chunk) },
            onError: { [weak store] error in
                store?.appendStreamChunk(error)
                store?.finishStreaming()
            },
            onDone: { [weak store] in store?.finishStreaming() }
        )
    }

    private func combinedSystemPrompt() -> String {
        let base = settings.systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let extra = activePrompt?.prompt.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if base.isEmpty { return extra }
        if extra.isEmpty { return base }
        return base + "\n\n" + extra
    }
}

private struct HintBar: View {
    var store: ConversationStore
    var hasInput: Bool

    var body: some View {
        HStack(spacing: 10) {
            if store.messages.contains(where: { $0.role == .assistant }) && store.mode == .oneShot {
                hintPill("↩", "chat")
            } else if hasInput {
                hintPill("↩", "send")
            }
            hintPill("⎋", "close")
        }
    }

    private func hintPill(_ key: String, _ label: String) -> some View {
        HStack(spacing: 3) {
            Text(key).font(.system(size: 11, weight: .medium)).foregroundStyle(Color.white.opacity(0.65))
            Text(label).font(.system(size: 11)).foregroundStyle(Color.white.opacity(0.55))
        }
    }
}

private struct PromptTag: View {
    var name: String
    var onRemove: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Text(name)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.78))
            Button {
                onRemove()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.38))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.06))
                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
        )
    }
}

private struct PromptPicker: View {
    var items: [PromptPickerItem]
    var selection: Int
    var onSelect: (PromptPickerItem) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element) { idx, item in
                Button {
                    onSelect(item)
                } label: {
                    HStack(spacing: 10) {
                        Text(item.name)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.9))
                        Spacer(minLength: 8)
                        if item.id == nil {
                            Text("default")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.white.opacity(0.5))
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .contentShape(Rectangle())
                    .background(idx == selection ? Color.white.opacity(0.10) : Color.clear)
                }
                .buttonStyle(.plain)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.black.opacity(0.82))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.12), lineWidth: 1))
        )
        .padding(.trailing, 10)
    }
}

struct LoadingDots: View {
    @State private var phase = 0
    private let timer = Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Color.white.opacity(phase == i ? 0.6 : 0.2))
                    .frame(width: 4, height: 4)
                    .animation(.easeInOut(duration: 0.2), value: phase)
            }
        }
        .onReceive(timer) { _ in phase = (phase + 1) % 3 }
    }
}
