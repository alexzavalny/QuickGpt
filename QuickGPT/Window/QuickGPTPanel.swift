// QuickGPT/Window/QuickGPTPanel.swift
import AppKit

final class QuickGPTPanel: NSPanel {
    static let width: CGFloat = 720

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: QuickGPTPanel.width, height: 64),
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        level = .floating
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        animationBehavior = .utilityWindow
        appearance = NSAppearance(named: .darkAqua)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
