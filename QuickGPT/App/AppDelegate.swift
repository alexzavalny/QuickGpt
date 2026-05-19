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
        windowManager.onRequestHide = { [weak self] in
            self?.hideWindow()
        }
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
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.openSettings() }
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

    func prepareForSettings() {
        if windowManager.isVisible { hideWindow() }
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            let panel = self.windowManager.panel
            if let win = NSApp.windows.first(where: { $0 !== panel && $0.canBecomeKey }) {
                win.orderFrontRegardless()
                NotificationCenter.default.addObserver(
                    forName: NSWindow.willCloseNotification, object: win, queue: .main
                ) { _ in NSApp.setActivationPolicy(.accessory) }
            }
        }
    }

    func openSettings() {
        prepareForSettings()
        NotificationCenter.default.post(name: .openSettingsRequested, object: nil)
    }
}
