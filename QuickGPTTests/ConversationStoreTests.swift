// QuickGPTTests/ConversationStoreTests.swift
import XCTest
@testable import QuickGPT

@MainActor
final class ConversationStoreTests: XCTestCase {

    func test_initialState() {
        let store = ConversationStore()
        XCTAssertTrue(store.messages.isEmpty)
        XCTAssertEqual(store.mode, .oneShot)
        XCTAssertFalse(store.isStreaming)
        XCTAssertTrue(store.streamingContent.isEmpty)
    }

    func test_addUserMessage() {
        let store = ConversationStore()
        store.addUserMessage("Hello")
        XCTAssertEqual(store.messages.count, 1)
        XCTAssertEqual(store.messages[0].role, .user)
        XCTAssertEqual(store.messages[0].content, "Hello")
    }

    func test_streaming_appendsContent() {
        let store = ConversationStore()
        store.startStreaming()
        store.appendStreamChunk("Hello")
        store.appendStreamChunk(" world")
        XCTAssertEqual(store.streamingContent, "Hello world")
        XCTAssertTrue(store.isStreaming)
    }

    func test_finishStreaming_addsAssistantMessage() {
        let store = ConversationStore()
        store.addUserMessage("Q")
        store.startStreaming()
        store.appendStreamChunk("Answer")
        store.finishStreaming()
        XCTAssertEqual(store.messages.count, 2)
        XCTAssertEqual(store.messages[1].role, .assistant)
        XCTAssertEqual(store.messages[1].content, "Answer")
        XCTAssertFalse(store.isStreaming)
        XCTAssertTrue(store.streamingContent.isEmpty)
    }

    func test_cancelStreaming_appendsStoppedSuffix() {
        let store = ConversationStore()
        store.startStreaming()
        store.appendStreamChunk("Partial")
        store.cancelStreaming()
        XCTAssertFalse(store.isStreaming)
        XCTAssertEqual(store.messages.last?.content, "Partial · stopped")
    }

    func test_promoteToChat_changesMode() {
        let store = ConversationStore()
        store.promoteToChat()
        XCTAssertEqual(store.mode, .chat)
    }

    func test_clear_resetsAll() {
        let store = ConversationStore()
        store.addUserMessage("Q")
        store.promoteToChat()
        store.clear()
        XCTAssertTrue(store.messages.isEmpty)
        XCTAssertEqual(store.mode, .oneShot)
        XCTAssertFalse(store.isStreaming)
        XCTAssertTrue(store.streamingContent.isEmpty)
    }

    func test_apiMessages_noSystemPrompt() {
        let store = ConversationStore()
        store.addUserMessage("Hello")
        let api = store.apiMessages
        XCTAssertEqual(api.count, 1)
        XCTAssertEqual(api[0]["role"], "user")
        XCTAssertEqual(api[0]["content"], "Hello")
    }

    func test_apiMessages_withSystemPrompt() {
        let store = ConversationStore()
        store.systemPrompt = "Be concise."
        store.addUserMessage("Hi")
        let api = store.apiMessages
        XCTAssertEqual(api.count, 2)
        XCTAssertEqual(api[0]["role"], "system")
        XCTAssertEqual(api[1]["role"], "user")
    }
}
