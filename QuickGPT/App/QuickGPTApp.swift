// QuickGPT/App/QuickGPTApp.swift
import SwiftUI

@main
struct QuickGPTApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        MenuBarExtra {
            Button("Show / Hide") { delegate.toggleWindow() }
            Divider()
            SettingsLink { Text("Settings…") }
                .keyboardShortcut(",", modifiers: .command)
            Divider()
            Button("Quit QuickGPT") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q", modifiers: .command)
        } label: {
            Text("✦").font(.system(size: 13, weight: .medium))
        }

        Settings {
            if let s = delegate.settings {
                SettingsView(settings: s)
            }
        }
    }
}
