// QuickGPT/Views/CodeBlockView.swift
import SwiftUI
import AppKit

struct CodeBlockView: NSViewRepresentable {
    let code: String

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = false
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = true

        let textView = NSTextView()
        textView.isEditable = false
        textView.isSelectable = true
        textView.backgroundColor = NSColor(white: 0, alpha: 0.42)
        textView.textContainerInset = NSSize(width: 14, height: 10)
        textView.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        textView.textColor = NSColor(red: 0.71, green: 0.82, blue: 1.0, alpha: 0.85)
        textView.string = code
        scrollView.documentView = textView
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        (nsView.documentView as? NSTextView)?.string = code
    }
}
