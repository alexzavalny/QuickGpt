// QuickGPT/Views/SettingsView.swift
import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettings

    @State private var apiKeyInput = ""
    @State private var showKey = false
    @State private var saveStatus: SaveStatus = .idle

    enum SaveStatus { case idle, saved, error(String) }

    var body: some View {
        Form {
            Section("OpenAI") {
                HStack {
                    if showKey {
                        TextField("sk-...", text: $apiKeyInput)
                    } else {
                        SecureField("sk-...", text: $apiKeyInput)
                    }
                    Button(showKey ? "Hide" : "Show") { showKey.toggle() }
                        .buttonStyle(.plain)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 12) {
                    Button("Save API Key") { saveAPIKey() }
                        .disabled(apiKeyInput.trimmingCharacters(in: .whitespaces).isEmpty
                            || apiKeyInput == placeholderMask)
                    switch saveStatus {
                    case .saved:
                        Label("Saved", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green).font(.caption)
                    case .error(let msg):
                        Text(msg).foregroundStyle(.red).font(.caption)
                    case .idle:
                        EmptyView()
                    }
                }
                Picker("Model", selection: $settings.model) {
                    Text("GPT-4o").tag("gpt-4o")
                    Text("GPT-4o mini").tag("gpt-4o-mini")
                    Text("GPT-4.1").tag("gpt-4.1")
                    Text("GPT-4.1 mini").tag("gpt-4.1-mini")
                }
            }

            Section("Hotkey") {
                LabeledContent("Trigger") {
                    Text("⌥ Space")
                        .font(.system(size: 12, design: .monospaced))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.secondary.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }

            Section("General") {
                Toggle("Launch at login", isOn: $settings.launchAtLogin)
                VStack(alignment: .leading, spacing: 6) {
                    Text("System prompt").font(.caption).foregroundStyle(.secondary)
                    TextEditor(text: $settings.systemPrompt)
                        .font(.system(size: 12))
                        .frame(height: 72)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.secondary.opacity(0.2)))
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .padding()
        .onAppear {
            apiKeyInput = settings.hasAPIKey ? placeholderMask : ""
        }
    }

    private let placeholderMask = "••••••••••••••••"

    private func saveAPIKey() {
        saveStatus = .idle
        let raw = apiKeyInput.trimmingCharacters(in: .whitespaces)
        guard raw != placeholderMask, !raw.isEmpty else { return }
        do {
            try settings.saveAPIKey(raw)
            saveStatus = .saved
            apiKeyInput = placeholderMask
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { saveStatus = .idle }
        } catch {
            saveStatus = .error("Failed to save")
        }
    }
}
