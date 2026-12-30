import SwiftUI

struct AssistantView: View {
    @State private var prompt = ""
    @State private var messages: [(String, Bool)] = [
        ("Welcome to Juno. Ask about coordinates, routes, map tools or GPS accuracy.", false)
    ]
    @State private var busy = false
    private let service = AssistantService(endpoint: nil)

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(messages.enumerated()), id: \.offset) { _, item in
                            HStack {
                                if item.1 { Spacer() }
                                Text(item.0).padding(13)
                                    .background(item.1 ? .white.opacity(0.16) : .purple.opacity(0.22),
                                                in: RoundedRectangle(cornerRadius: 16))
                                if !item.1 { Spacer() }
                            }
                        }
                    }.padding()
                }
                HStack {
                    TextField("Ask Juno…", text: $prompt, axis: .vertical).lineLimit(1...4)
                    Button { send() } label: { Image(systemName: "arrow.up.circle.fill").font(.title).foregroundStyle(.white) }
                        .disabled(prompt.trimmingCharacters(in: .whitespaces).isEmpty || busy)
                }.padding().background(.ultraThinMaterial)
            }
            .navigationTitle("Juno Assistant")
        }
    }

    private func send() {
        let text = prompt.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        prompt = ""; messages.append((text, true)); busy = true
        Task {
            let answer = (try? await service.reply(to: text)) ?? "I couldn't complete that request. Check your connection and configuration."
            messages.append((answer, false)); busy = false
        }
    }
}
