// QuickGPT/Views/SettingsView.swift
import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettings

    @State private var apiKeyInput = ""
    @State private var showKey = false
    @State private var saveStatus: SaveStatus = .idle
    @State private var availableModels: [String] = []
    @State private var isLoadingModels = false

    private let openAI = OpenAIService()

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
                HStack {
                    Picker("Model", selection: $settings.model) {
                        if availableModels.isEmpty {
                            Text("GPT-4.1").tag("gpt-4.1")
                            Text("GPT-4.1 mini").tag("gpt-4.1-mini")
                            Text("GPT-4.1 nano").tag("gpt-4.1-nano")
                            Divider()
                            Text("o4-mini").tag("o4-mini")
                            Text("o3").tag("o3")
                            Text("o3-mini").tag("o3-mini")
                            Divider()
                            Text("GPT-4o").tag("gpt-4o")
                            Text("GPT-4o mini").tag("gpt-4o-mini")
                        } else {
                            ForEach(availableModels, id: \.self) { id in
                                Text(id).tag(id)
                            }
                        }
                    }
                    Button {
                        Task { await refreshModels() }
                    } label: {
                        if isLoadingModels {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(isLoadingModels || !settings.hasAPIKey)
                    .help(settings.hasAPIKey ? "Fetch models from OpenAI" : "Add API key first")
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
                    Text("Default system prompt").font(.caption).foregroundStyle(.secondary)
                    TextEditor(text: $settings.systemPrompt)
                        .font(.system(size: 12))
                        .frame(height: 72)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.secondary.opacity(0.2)))
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Prompt library").font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button("Add") { addPrompt() }
                            .buttonStyle(.plain)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if settings.promptLibrary.isEmpty {
                        Text("Type “/” in the input to pick a prompt.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach($settings.promptLibrary) { $prompt in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 10) {
                                    TextField("Name", text: $prompt.name)
                                        .textFieldStyle(.roundedBorder)
                                    Button(role: .destructive) {
                                        removePrompt(id: prompt.id)
                                    } label: {
                                        Image(systemName: "trash")
                                    }
                                    .buttonStyle(.plain)
                                    .help("Delete")
                                }
                                TextEditor(text: $prompt.prompt)
                                    .font(.system(size: 12))
                                    .frame(height: 64)
                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.secondary.opacity(0.2)))
                            }
                            .padding(.vertical, 6)
                        }
                    }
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

    private func refreshModels() async {
        guard settings.hasAPIKey else { return }
        isLoadingModels = true
        defer { isLoadingModels = false }
        do {
            availableModels = try await openAI.fetchModels(apiKey: settings.apiKey)
        } catch {
            // keep current list on failure
        }
    }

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

    private func addPrompt() {
        settings.promptLibrary.append(PromptTemplate(name: "New prompt", prompt: ""))
    }

    private func removePrompt(id: UUID) {
        settings.promptLibrary.removeAll(where: { $0.id == id })
    }
}
