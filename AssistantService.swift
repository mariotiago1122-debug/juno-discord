import Foundation

/// The app intentionally ships without a client-side secret.
/// Connect this client to your own authenticated HTTPS backend before enabling
/// remote AI. The backend should store provider credentials and enforce limits.
struct AssistantService {
    let endpoint: URL?

    func reply(to prompt: String) async throws -> String {
        guard let endpoint else {
            return "I can help with coordinates, routes and GPS concepts. Remote AI is not configured yet. Add a private HTTPS backend endpoint in app configuration; never embed an AI provider key in the iOS binary."
        }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["message": prompt])
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        let object = try JSONSerialization.jsonObject(with: data) as? [String: String]
        return object?["reply"] ?? "The assistant returned an unexpected response."
    }
}
