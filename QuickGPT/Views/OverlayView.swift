// QuickGPT/Views/OverlayView.swift
import SwiftUI

struct OverlayView: View {
    var store: ConversationStore
    var settings: AppSettings
    var onHide: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if store.mode == .chat {
                ChatModeHeader(onClear: { store.clear() })
                GlassDivider()
                ChatHistoryView(
                    messages: store.messages,
                    streamingContent: store.streamingContent,
                    isStreaming: store.isStreaming
                )
                GlassDivider()
                InputBar(store: store, settings: settings, onHide: onHide)
            } else {
                InputBar(store: store, settings: settings, onHide: onHide)
                if hasResponse {
                    GlassDivider()
                    ResponseView(store: store, onHide: onHide)
                }
            }
        }
        .background {
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Rectangle().fill(Color.black.opacity(0.38))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .environment(\.colorScheme, .dark)
        .frame(width: 720)
        .fixedSize(horizontal: false, vertical: true)
        .background(
            GeometryReader { geo in
                Color.clear.preference(key: ViewHeightKey.self, value: geo.size.height)
            }
        )
        .onPreferenceChange(ViewHeightKey.self) { height in
            NotificationCenter.default.post(name: .overlayHeightChanged, object: height)
        }
        .onKeyPress(.escape) {
            onHide()
            return .handled
        }
    }

    private var hasResponse: Bool {
        store.isStreaming || !store.streamingContent.isEmpty ||
        store.messages.contains(where: { $0.role == .assistant })
    }
}

struct GlassDivider: View {
    var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [.clear, Color.white.opacity(0.18), Color.white.opacity(0.22),
                             Color.white.opacity(0.18), .clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: 1)
    }
}

private struct ChatModeHeader: View {
    var onClear: () -> Void
    var body: some View {
        HStack {
            HStack(spacing: 5) {
                Circle()
                    .fill(Color(red: 0.47, green: 0.71, blue: 1.0).opacity(0.7))
                    .frame(width: 5, height: 5)
                Text("Chat")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color(red: 0.47, green: 0.71, blue: 1.0).opacity(0.8))
                    .textCase(.uppercase)
                    .kerning(0.5)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(Color(red: 0.39, green: 0.63, blue: 1.0).opacity(0.18))
                    .overlay(Capsule().stroke(Color(red: 0.39, green: 0.63, blue: 1.0).opacity(0.32), lineWidth: 1))
            )
            Spacer()
            Button("Clear ×") { onClear() }
                .font(.system(size: 11))
                .foregroundStyle(Color.white.opacity(0.6))
                .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}

struct ViewHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}
