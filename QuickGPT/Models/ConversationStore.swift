// QuickGPT/Models/ConversationStore.swift
import Observation

enum ConversationMode: Equatable {
    case oneShot, chat
}

@Observable
@MainActor
final class ConversationStore {
    var messages: [Message] = []
    var mode: ConversationMode = .oneShot
    var isStreaming: Bool = false
    var streamingContent: String = ""
    var systemPrompt: String = ""
    var activeStreamTask: Task<Void, Never>?

    func addUserMessage(_ content: String) {
        messages.append(Message(role: .user, content: content))
    }

    func startStreaming() {
        isStreaming = true
        streamingContent = ""
    }

    func appendStreamChunk(_ chunk: String) {
        streamingContent += chunk
    }

    func finishStreaming() {
        guard isStreaming else { return }
        messages.append(Message(role: .assistant, content: streamingContent))
        streamingContent = ""
        isStreaming = false
        activeStreamTask = nil
    }

    func cancelStreaming() {
        guard isStreaming else { return }
        activeStreamTask = nil
        if !streamingContent.isEmpty {
            let partial = streamingContent + " · stopped"
            messages.append(Message(role: .assistant, content: partial))
        }
        streamingContent = ""
        isStreaming = false
    }

    func cancelAndStop() {
        activeStreamTask?.cancel()
        activeStreamTask = nil
        cancelStreaming()
    }

    func promoteToChat() {
        mode = .chat
    }

    func clear() {
        activeStreamTask?.cancel()
        activeStreamTask = nil
        messages = []
        mode = .oneShot
        isStreaming = false
        streamingContent = ""
    }

    var apiMessages: [[String: String]] {
        var result: [[String: String]] = []
        if !systemPrompt.isEmpty {
            result.append(["role": "system", "content": systemPrompt])
        }
        result += messages.map { ["role": $0.role.rawValue, "content": $0.content] }
        return result
    }

    var lastUserMessage: String? {
        messages.last(where: { $0.role == .user })?.content
    }
}
