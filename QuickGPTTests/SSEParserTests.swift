// QuickGPTTests/SSEParserTests.swift
import XCTest
@testable import QuickGPT

final class SSEParserTests: XCTestCase {

    func test_parsesContentChunk() {
        let line = #"data: {"id":"1","choices":[{"delta":{"content":"Hello"},"index":0}],"object":"chat.completion.chunk"}"#
        XCTAssertEqual(SSEParser.parseChunk(line), "Hello")
    }

    func test_returnsNilForDoneLine() {
        XCTAssertNil(SSEParser.parseChunk("data: [DONE]"))
    }

    func test_returnsNilForNonDataLine() {
        XCTAssertNil(SSEParser.parseChunk(": keep-alive"))
        XCTAssertNil(SSEParser.parseChunk(""))
        XCTAssertNil(SSEParser.parseChunk("event: message"))
    }

    func test_returnsNilForNullContent() {
        let line = #"data: {"id":"1","choices":[{"delta":{},"index":0}],"object":"chat.completion.chunk"}"#
        XCTAssertNil(SSEParser.parseChunk(line))
    }

    func test_parsesEmptyStringContent() {
        let line = #"data: {"id":"1","choices":[{"delta":{"content":""},"index":0}],"object":"chat.completion.chunk"}"#
        XCTAssertEqual(SSEParser.parseChunk(line), "")
    }
}
