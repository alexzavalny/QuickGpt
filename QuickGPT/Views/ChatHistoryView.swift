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
                .foregroundStyle(Color(red: 0.78, green: 0.88, blue: 1.0))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    Color(red: 0.39, green: 0.63, blue: 1.0).opacity(0.18)
                        .clipShape(UnevenRoundedRectangle(cornerRadii:
                            .init(topLeading: 14, bottomLeading: 14, bottomTrailing: 4, topTrailing: 14)
                        ))
                )
                .overlay(
                    UnevenRoundedRectangle(cornerRadii:
                        .init(topLeading: 14, bottomLeading: 14, bottomTrailing: 4, topTrailing: 14)
                    )
                    .stroke(Color(red: 0.39, green: 0.63, blue: 1.0).opacity(0.25), lineWidth: 1)
                )
        }
    }
}

private struct AssistantBubble: View {
    let content: String
    var body: some View {
        HStack {
            MarkdownView(text: content)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    Color.white.opacity(0.06)
                        .clipShape(UnevenRoundedRectangle(cornerRadii:
                            .init(topLeading: 14, bottomLeading: 4, bottomTrailing: 14, topTrailing: 14)
                        ))
                )
                .overlay(
                    UnevenRoundedRectangle(cornerRadii:
                        .init(topLeading: 14, bottomLeading: 4, bottomTrailing: 14, topTrailing: 14)
                    )
                    .stroke(Color.white.opacity(0.09), lineWidth: 1)
                )
            Spacer(minLength: 60)
        }
    }
}
