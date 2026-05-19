// QuickGPT/Services/SSEParser.swift
import Foundation

enum SSEParser {
    private struct StreamChunk: Decodable {
        let choices: [Choice]
        struct Choice: Decodable {
            let delta: Delta
        }
        struct Delta: Decodable {
            let content: String?
        }
    }

    static func parseChunk(_ line: String) -> String? {
        guard line.hasPrefix("data: ") else { return nil }
        let payload = String(line.dropFirst(6))
        guard payload != "[DONE]" else { return nil }
        guard let data = payload.data(using: .utf8),
              let chunk = try? JSONDecoder().decode(StreamChunk.self, from: data)
        else { return nil }
        return chunk.choices.first?.delta.content
    }
}
