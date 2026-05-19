// QuickGPT/Models/PromptTemplate.swift
import Foundation

struct PromptTemplate: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var prompt: String

    init(id: UUID = UUID(), name: String, prompt: String) {
        self.id = id
        self.name = name
        self.prompt = prompt
    }
}

