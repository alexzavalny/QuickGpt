// QuickGPT/Models/AppSettings.swift
import SwiftUI
import ServiceManagement

@Observable
@MainActor
final class AppSettings {
    var model: String = UserDefaults.standard.string(forKey: "model") ?? "gpt-4.1" {
        didSet { UserDefaults.standard.set(model, forKey: "model") }
    }

    // Key code 49 = Space; 2048 = optionKey (avoids Carbon import)
    var hotkeyKeyCode: UInt32 = {
        let stored = UserDefaults.standard.integer(forKey: "hotkeyKeyCode")
        return stored == 0 ? 49 : UInt32(stored)
    }() {
        didSet { UserDefaults.standard.set(Int(hotkeyKeyCode), forKey: "hotkeyKeyCode") }
    }

    var hotkeyModifiers: UInt32 = {
        let stored = UserDefaults.standard.integer(forKey: "hotkeyModifiers")
        return stored == 0 ? 2048 : UInt32(stored) // 2048 = optionKey (avoids Carbon import)
    }() {
        didSet { UserDefaults.standard.set(Int(hotkeyModifiers), forKey: "hotkeyModifiers") }
    }

    var launchAtLogin: Bool = UserDefaults.standard.bool(forKey: "launchAtLogin") {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: "launchAtLogin")
            if launchAtLogin {
                try? SMAppService.mainApp.register()
            } else {
                try? SMAppService.mainApp.unregister()
            }
        }
    }

    var systemPrompt: String = UserDefaults.standard.string(forKey: "systemPrompt") ?? "" {
        didSet { UserDefaults.standard.set(systemPrompt, forKey: "systemPrompt") }
    }

    @ObservationIgnored var apiKey: String = ""
    var hasAPIKey: Bool { !apiKey.trimmingCharacters(in: .whitespaces).isEmpty }

    func loadAPIKey() {
        apiKey = (try? KeychainService.loadAPIKey()) ?? ""
    }

    func saveAPIKey(_ key: String) throws {
        let trimmed = key.trimmingCharacters(in: .whitespaces)
        try KeychainService.saveAPIKey(trimmed)
        apiKey = trimmed
    }

    func clearAPIKey() throws {
        try KeychainService.deleteAPIKey()
        apiKey = ""
    }
}
