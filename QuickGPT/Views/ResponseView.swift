// QuickGPT/Views/ResponseView.swift
import SwiftUI

struct ResponseView: View {
    var store: ConversationStore
    var onHide: () -> Void

    @State private var isHovered = false
    @State private var copied = false

    private var displayText: String {
        if store.isStreaming { return store.streamingContent }
        return store.messages.last(where: { $0.role == .assistant })?.content ?? ""
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ScrollViewReader { proxy in
                ScrollView {
                    MarkdownView(text: displayText)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id("bottom")
                }
                .frame(maxHeight: 420)
                .onChange(of: displayText) { _, _ in
                    withAnimation { proxy.scrollTo("bottom", anchor: .bottom) }
                }
            }

            if !store.isStreaming && !displayText.isEmpty {
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(displayText, forType: .string)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
                } label: {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 11))
                        .foregroundStyle(copied ? Color.green.opacity(0.9) : Color.white.opacity(0.65))
                        .frame(width: 24, height: 24)
                        .background(Color.white.opacity(isHovered ? 0.18 : 0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .opacity(isHovered || copied ? 1 : 0.45)
                .animation(.easeInOut(duration: 0.15), value: isHovered)
                .padding(8)
                .onHover { isHovered = $0 }
            }
        }
    }
}

// MARK: - MarkdownView

struct MarkdownView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(segments.enumerated()), id: \.offset) { _, seg in
                switch seg {
                case .prose(let s):
                    Text(attributed(s))
                        .font(.system(size: 14))
                        .foregroundStyle(Color.white.opacity(0.92))
                        .lineSpacing(4)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case .code(let c):
                    CodeBlockView(code: c)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 40)
                        .background(Color.black.opacity(0.42))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.white.opacity(0.14), lineWidth: 1)
                        )
                }
            }
        }
    }

    private enum Segment { case prose(String), code(String) }

    private var segments: [Segment] {
        var result: [Segment] = []
        let parts = text.components(separatedBy: "```")
        for (i, part) in parts.enumerated() {
            if i.isMultiple(of: 2) {
                if !part.isEmpty { result.append(.prose(part)) }
            } else {
                let lines = part.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
                let code = lines.count > 1 ? String(lines[1]) : String(lines.first ?? "")
                result.append(.code(code))
            }
        }
        return result
    }

    private static let boldPat = /\*\*(.+?)\*\*/
    private static let codePat = /`([^`]+)`/

    private func attributed(_ raw: String) -> AttributedString {
        var result = AttributedString()
        var remaining = raw

        while !remaining.isEmpty {
            let bm = remaining.firstMatch(of: Self.boldPat)
            let cm = remaining.firstMatch(of: Self.codePat)

            struct Match { let range: Range<String.Index>; let attr: AttributedString }
            let next: Match? = {
                if let b = bm, let c = cm {
                    return b.range.lowerBound < c.range.lowerBound
                        ? Match(range: b.range, attr: bold(String(b.output.1)))
                        : Match(range: c.range, attr: inlineCode(String(c.output.1)))
                } else if let b = bm { return Match(range: b.range, attr: bold(String(b.output.1))) }
                else if let c = cm { return Match(range: c.range, attr: inlineCode(String(c.output.1))) }
                return nil
            }()

            if let m = next {
                let before = String(remaining[remaining.startIndex..<m.range.lowerBound])
                if !before.isEmpty { result += AttributedString(before) }
                result += m.attr
                remaining = String(remaining[m.range.upperBound...])
            } else {
                result += AttributedString(remaining)
                break
            }
        }
        return result
    }

    private func bold(_ s: String) -> AttributedString {
        var a = AttributedString(s)
        a.font = .system(size: 14).bold()
        return a
    }

    private func inlineCode(_ s: String) -> AttributedString {
        var a = AttributedString(s)
        a.font = .system(size: 12).monospaced()
        a.backgroundColor = .init(nsColor: NSColor(white: 0, alpha: 0.35))
        return a
    }
}
