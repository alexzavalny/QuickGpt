// QuickGPT/Services/OpenAIService.swift
import Foundation

enum OpenAIError: Error, LocalizedError {
    case invalidResponse(Int)
    case networkError

    var errorDescription: String? {
        switch self {
        case .invalidResponse(401): return "Invalid API key — check Settings"
        case .invalidResponse(429): return "Rate limited — try again shortly"
        case .invalidResponse:      return "Something went wrong · Retry ↩"
        case .networkError:         return "No connection"
        }
    }
}

private struct OpenAIRequest: Encodable {
    let model: String
    let messages: [[String: String]]
    let stream = true
}

final class OpenAIService: Sendable {
    private let baseURL = URL(string: "https://api.openai.com/v1/chat/completions")!
    private let modelsURL = URL(string: "https://api.openai.com/v1/models")!

    func fetchModels(apiKey: String) async throws -> [String] {
        var request = URLRequest(url: modelsURL)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw OpenAIError.invalidResponse((response as? HTTPURLResponse)?.statusCode ?? 0)
        }
        struct ModelsResponse: Decodable { struct Model: Decodable { let id: String }; let data: [Model] }
        let decoded = try JSONDecoder().decode(ModelsResponse.self, from: data)
        let excluded = ["embed", "whisper", "tts", "dall-e", "moderation", "realtime", "audio", "transcribe", "search"]
        return decoded.data
            .map(\.id)
            .filter { id in
                (id.hasPrefix("gpt-") || id.hasPrefix("o1") || id.hasPrefix("o3") || id.hasPrefix("o4"))
                && !excluded.contains(where: { id.contains($0) })
            }
            .sorted { $0 > $1 }
    }

    func stream(
        apiKey: String,
        model: String,
        messages: [[String: String]],
        onChunk: @escaping @MainActor @Sendable (String) -> Void,
        onError: @escaping @MainActor @Sendable (String) -> Void,
        onDone: @escaping @MainActor @Sendable () -> Void
    ) -> Task<Void, Never> {
        Task {
            do {
                var request = URLRequest(url: baseURL)
                request.httpMethod = "POST"
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = try JSONEncoder().encode(OpenAIRequest(model: model, messages: messages))

                let (asyncBytes, response) = try await URLSession.shared.bytes(for: request)

                guard let http = response as? HTTPURLResponse else {
                    await onError(OpenAIError.invalidResponse(0).localizedDescription)
                    await onDone()
                    return
                }
                guard http.statusCode == 200 else {
                    await onError(OpenAIError.invalidResponse(http.statusCode).localizedDescription)
                    await onDone()
                    return
                }

                for try await line in asyncBytes.lines {
                    try Task.checkCancellation()
                    if let content = SSEParser.parseChunk(line) {
                        await onChunk(content)
                    }
                }
                await onDone()
            } catch is CancellationError {
                // Caller handles via store.cancelAndStop()
            } catch let urlError as URLError {
                switch urlError.code {
                case .notConnectedToInternet, .networkConnectionLost, .timedOut,
                     .dnsLookupFailed, .cannotFindHost, .cannotConnectToHost:
                    await onError(OpenAIError.networkError.localizedDescription)
                default:
                    await onError(OpenAIError.invalidResponse(0).localizedDescription)
                }
                await onDone()
            } catch {
                await onError(OpenAIError.invalidResponse(0).localizedDescription)
                await onDone()
            }
        }
    }
}
