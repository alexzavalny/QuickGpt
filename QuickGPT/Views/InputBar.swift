// QuickGPT/Views/InputBar.swift
import SwiftUI

struct InputBar: View {
    var store: ConversationStore
    var settings: AppSettings
    var onHide: () -> Void

    @State private var text = ""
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
            }

            if store.isStreaming {
                LoadingDots()
            } else {
                HintBar(store: store, hasInput: !text.isEmpty)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .onAppear { isFocused = true }
        .onChange(of: store.isStreaming) { _, isStreaming in
            if !isStreaming { isFocused = true }
        }
    }

    private func handleSubmit() {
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
        store.systemPrompt = settings.systemPrompt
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
