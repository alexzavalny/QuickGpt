// QuickGPTTests/KeychainServiceTests.swift
import XCTest
@testable import QuickGPT

final class KeychainServiceTests: XCTestCase {
    private let testService = "com.quickgpt.app.test"

    override func tearDown() {
        try? KeychainService.deleteAPIKey(service: testService)
    }

    func test_saveAndLoad() throws {
        try KeychainService.saveAPIKey("sk-test-key", service: testService)
        let loaded = try KeychainService.loadAPIKey(service: testService)
        XCTAssertEqual(loaded, "sk-test-key")
    }

    func test_loadThrowsItemNotFound() {
        XCTAssertThrowsError(try KeychainService.loadAPIKey(service: testService)) { error in
            XCTAssertEqual(error as? KeychainError, .itemNotFound)
        }
    }

    func test_saveOverwritesPrevious() throws {
        try KeychainService.saveAPIKey("sk-first", service: testService)
        try KeychainService.saveAPIKey("sk-second", service: testService)
        let loaded = try KeychainService.loadAPIKey(service: testService)
        XCTAssertEqual(loaded, "sk-second")
    }

    func test_deleteRemovesItem() throws {
        try KeychainService.saveAPIKey("sk-test", service: testService)
        try KeychainService.deleteAPIKey(service: testService)
        XCTAssertThrowsError(try KeychainService.loadAPIKey(service: testService))
    }
}
