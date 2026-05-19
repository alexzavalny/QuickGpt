// QuickGPT/App/QuickGPTApp.swift
import SwiftUI

@main
struct QuickGPTApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarContent(delegate: delegate)
        } label: {
            Text("✦").font(.system(size: 13, weight: .medium))
        }

        Settings {
            SettingsView(settings: delegate.settings)
                .background(SettingsOpener())
        }
    }
}

private struct SettingsOpener: View {
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Color.clear.frame(width: 0, height: 0)
            .onReceive(NotificationCenter.default.publisher(for: .openSettingsRequested)) { _ in
                openSettings()
            }
    }
}

private struct MenuBarContent: View {
    var delegate: AppDelegate
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Button("Show / Hide") { delegate.toggleWindow() }
        Divider()
        Button("Settings…") {
            delegate.prepareForSettings()
            openSettings()
        }
        .keyboardShortcut(",", modifiers: .command)
        Divider()
        Button("Quit QuickGPT") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q", modifiers: .command)
    }
}
