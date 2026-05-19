// QuickGPT/Window/WindowManager.swift
import AppKit
import SwiftUI

@MainActor
final class WindowManager {
    private static let topMargin: CGFloat = 48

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
        positionTopCenter()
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

    private func positionTopCenter(height: CGFloat? = nil) {
        guard let screen = NSScreen.main else { return }
        let visibleFrame = screen.visibleFrame

        let h = height ?? panel.frame.height
        let x = (visibleFrame.width - QuickGPTPanel.width) / 2 + visibleFrame.minX

        let unclampedY = visibleFrame.maxY - Self.topMargin - h
        let y = max(visibleFrame.minY, unclampedY)

        panel.setFrame(NSRect(x: x, y: y, width: QuickGPTPanel.width, height: h), display: false)
    }

    private func updateHeight(_ height: CGFloat) {
        guard let screen = NSScreen.main else { return }
        let visibleFrame = screen.visibleFrame

        let x = (visibleFrame.width - QuickGPTPanel.width) / 2 + visibleFrame.minX

        let unclampedY = visibleFrame.maxY - Self.topMargin - height
        let y = max(visibleFrame.minY, unclampedY)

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
