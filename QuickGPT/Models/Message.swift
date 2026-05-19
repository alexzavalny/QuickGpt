// QuickGPT/Models/Message.swift
import Foundation

struct Message: Identifiable, Equatable, Sendable {
    let id: UUID
    let role: Role
    var content: String

    init(id: UUID = UUID(), role: Role, content: String) {
        self.id = id
        self.role = role
        self.content = content
    }

    enum Role: String, Codable, Equatable, Sendable {
        case user, assistant, system
    }
}
