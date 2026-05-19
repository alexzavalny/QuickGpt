// QuickGPT/Views/ChatHistoryView.swift
import SwiftUI

struct ChatHistoryView: View {
    let messages: [Message]
    let streamingContent: String
    let isStreaming: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(messages) { msg in
                        switch msg.role {
                        case .user:
                            UserBubble(content: msg.content).id(msg.id)
                        case .assistant:
                            AssistantBubble(content: msg.content).id(msg.id)
                        case .system:
                            EmptyView()
                        }
                    }
                    if isStreaming && !streamingContent.isEmpty {
                        AssistantBubble(content: streamingContent).id("streaming")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .frame(maxHeight: 360)
            .onChange(of: streamingContent) { _, _ in
                withAnimation { proxy.scrollTo("streaming", anchor: .bottom) }
            }
            .onChange(of: messages.count) { _, _ in
                if let last = messages.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }
}

private struct UserBubble: View {
    let content: String
    var body: some View {
        HStack {
            Spacer(minLength: 60)
            Text(content)
                .font(.system(size: 13))
                .foregroundStyle(Color.white.opacity(0.92))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    Color(red: 0.39, green: 0.63, blue: 1.0).opacity(0.32)
                        .clipShape(UnevenRoundedRectangle(cornerRadii:
                            .init(topLeading: 14, bottomLeading: 14, bottomTrailing: 4, topTrailing: 14)
                        ))
                )
                .overlay(
                    UnevenRoundedRectangle(cornerRadii:
                        .init(topLeading: 14, bottomLeading: 14, bottomTrailing: 4, topTrailing: 14)
                    )
                    .stroke(Color(red: 0.39, green: 0.63, blue: 1.0).opacity(0.42), lineWidth: 1)
                )
        }
    }
}

private struct AssistantBubble: View {
    let content: String
    @State private var isHovered = false
    @State private var copied = false

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            MarkdownView(text: content)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    Color.white.opacity(0.11)
                        .clipShape(UnevenRoundedRectangle(cornerRadii:
                            .init(topLeading: 14, bottomLeading: 4, bottomTrailing: 14, topTrailing: 14)
                        ))
                )
                .overlay(
                    UnevenRoundedRectangle(cornerRadii:
                        .init(topLeading: 14, bottomLeading: 4, bottomTrailing: 14, topTrailing: 14)
                    )
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
                )

            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(content, forType: .string)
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

            Spacer(minLength: 30)
        }
        .onHover { isHovered = $0 }
    }
}
