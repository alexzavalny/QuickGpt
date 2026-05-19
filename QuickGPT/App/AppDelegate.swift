// QuickGPT/App/AppDelegate.swift
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = ConversationStore()
    let settings = AppSettings()
    var windowManager: WindowManager!
    var hotkeyManager: HotkeyManager!

    func applicationDidFinishLaunching(_ notification: Notification) {
        settings.loadAPIKey()

        windowManager = WindowManager()
        windowManager.setContent(
            OverlayView(store: store, settings: settings, onHide: { [weak self] in
                self?.hideWindow()
            })
        )

        hotkeyManager = HotkeyManager()
        hotkeyManager.onActivate = { [weak self] in self?.toggleWindow() }
        hotkeyManager.register(
            keyCode: settings.hotkeyKeyCode,
            modifiers: settings.hotkeyModifiers
        )

        if !settings.hasAPIKey {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            }
        }
    }

    func toggleWindow() {
        windowManager.isVisible ? hideWindow() : showWindow()
    }

    func showWindow() {
        windowManager.show()
    }

    func hideWindow() {
        if store.isStreaming { store.cancelAndStop() }
        windowManager.hide()
        if store.mode == .oneShot { store.clear() }
    }
}
