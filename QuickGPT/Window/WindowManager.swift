// QuickGPT/Window/WindowManager.swift
import AppKit
import SwiftUI

@MainActor
final class WindowManager {
    private(set) var panel: QuickGPTPanel
    private(set) var isVisible: Bool = false
    nonisolated(unsafe) private var heightObserver: NSObjectProtocol?

    init() {
        panel = QuickGPTPanel()
        heightObserver = NotificationCenter.default.addObserver(
            forName: .overlayHeightChanged,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let height = note.object as? CGFloat, height > 0 else { return }
            self?.updateHeight(max(64, height))
        }
    }

    deinit {
        if let observer = heightObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    func setContent<V: View>(_ view: V) {
        let hv = NSHostingView(rootView: view.preferredColorScheme(.dark))
        hv.appearance = NSAppearance(named: .darkAqua)
        panel.contentView = hv
    }

    func show() {
        center()
        panel.makeKeyAndOrderFront(nil)
        isVisible = true
    }

    func hide() {
        panel.orderOut(nil)
        isVisible = false
    }

    func toggle() {
        isVisible ? hide() : show()
    }

    private func center() {
        guard let screen = NSScreen.main else { return }
        let h = panel.frame.height
        let x = (screen.visibleFrame.width - QuickGPTPanel.width) / 2 + screen.visibleFrame.minX
        let y = (screen.visibleFrame.height - h) / 2 + screen.visibleFrame.minY
        panel.setFrame(NSRect(x: x, y: y, width: QuickGPTPanel.width, height: h), display: false)
    }

    private func updateHeight(_ height: CGFloat) {
        guard let screen = NSScreen.main else { return }
        let x = (screen.visibleFrame.width - QuickGPTPanel.width) / 2 + screen.visibleFrame.minX
        let y = (screen.visibleFrame.height - height) / 2 + screen.visibleFrame.minY
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(
                NSRect(x: x, y: y, width: QuickGPTPanel.width, height: height),
                display: true
            )
        }
    }
}
