import Foundation
import Combine
import AuthenticationServices
import CryptoKit
import Security
import UIKit

struct DiscordProfile: Decodable, Equatable {
    let id: String
    let username: String
    let global_name: String?
    let avatar: String?

    var displayName: String { global_name ?? username }

    var avatarURL: URL? {
        guard let avatar else { return nil }
        return URL(string: "https://cdn.discordapp.com/avatars/\(id)/\(avatar).png?size=128")
    }
}

@MainActor
final class DiscordAuthService: NSObject, ObservableObject, ASWebAuthenticationPresentationContextProviding {
    @Published private(set) var profile: DiscordProfile?
    @Published private(set) var isLoading = false
    @Published private(set) var hasCheckedSession = false
    @Published var errorMessage: String?

    // Create an OAuth2 application in Discord Developer Portal and paste its
    // Application ID here. This is a public identifier, not a client secret.
    private let clientID = "YOUR_DISCORD_APPLICATION_CLIENT_ID"
    private let redirectURI = "junogps://oauth/discord"
    private let callbackScheme = "junogps"
    private let apiBase = URL(string: "https://discord.com/api/v10")!

    private var webSession: ASWebAuthenticationSession?
    private var codeVerifier: String?
    private var expectedState: String?

    private let accessTokenKey = "discord.access-token"
    private let refreshTokenKey = "discord.refresh-token"

    var isAuthenticated: Bool { profile != nil }

    func signIn() {
        guard clientID != "YOUR_DISCORD_APPLICATION_CLIENT_ID",
              !clientID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Add your Discord Application ID in DiscordAuthService.swift first."
            return
        }

        do {
            let verifier = Self.randomURLSafeString(byteCount: 32)
            let challenge = Self.base64URL(SHA256.hash(data: Data(verifier.utf8)))
            let state = Self.randomURLSafeString(byteCount: 24)
            codeVerifier = verifier
            expectedState = state

            var components = URLComponents(string: "https://discord.com/oauth2/authorize")!
            components.queryItems = [
                URLQueryItem(name: "client_id", value: clientID),
                URLQueryItem(name: "redirect_uri", value: redirectURI),
                URLQueryItem(name: "response_type", value: "code"),
                URLQueryItem(name: "scope", value: "identify"),
                URLQueryItem(name: "state", value: state),
                URLQueryItem(name: "code_challenge", value: challenge),
                URLQueryItem(name: "code_challenge_method", value: "S256")
            ]
            guard let url = components.url else { throw AuthError.invalidAuthorizationURL }

            let session = ASWebAuthenticationSession(url: url, callbackURLScheme: callbackScheme) { [weak self] callback, error in
                Task { @MainActor in
                    guard let self else { return }
                    self.webSession = nil
                    if let error {
                        self.errorMessage = (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin
                            ? nil : "Discord sign-in did not finish: \(error.localizedDescription)"
                        return
                    }
                    guard let callback,
                          let parts = URLComponents(url: callback, resolvingAgainstBaseURL: false) else {
                        self.errorMessage = "Discord returned an invalid sign-in response."
                        return
                    }
                    let values = Dictionary(parts.queryItems?.map { ($0.name, $0.value ?? "") } ?? [],
                                            uniquingKeysWith: { first, _ in first })
                    guard values["state"] == self.expectedState,
                          values["iss"] == "https://discord.com",
                          let code = values["code"],
                          let verifier = self.codeVerifier else {
                        self.errorMessage = "The Discord sign-in response could not be verified. Please try again."
                        self.clearPendingAuth()
                        return
                    }
                    self.clearPendingAuth()
                    await self.exchangeCode(code, verifier: verifier)
                }
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            webSession = session
            isLoading = true
            errorMessage = nil
            guard session.start() else {
                isLoading = false
                errorMessage = "Could not open the Discord sign-in page."
                webSession = nil
                return
            }
        } catch {
            errorMessage = "Could not start Discord sign-in: \(error.localizedDescription)"
        }
    }

    func restoreSession() async {
        defer { hasCheckedSession = true }
        guard let token = Keychain.read(accessTokenKey) else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            profile = try await fetchProfile(accessToken: token)
        } catch {
            if let refresh = Keychain.read(refreshTokenKey),
               let newTokens = try? await refreshAccessToken(refresh) {
                save(newTokens)
                profile = try? await fetchProfile(accessToken: newTokens.access_token)
            } else {
                signOutLocally()
            }
        }
    }

    func signOut() async {
        if let token = Keychain.read(accessTokenKey) {
            var request = URLRequest(url: URL(string: "https://discord.com/api/oauth2/token/revoke")!)
            request.httpMethod = "POST"
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.httpBody = Self.formBody([
                "client_id": clientID,
                "token": token,
                "token_type_hint": "access_token"
            ])
            _ = try? await URLSession.shared.data(for: request)
        }
        signOutLocally()
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) ?? UIWindow(frame: .zero)
    }

    private func exchangeCode(_ code: String, verifier: String) async {
        isLoading = true
        defer { isLoading = false }
        do {
            var request = URLRequest(url: URL(string: "https://discord.com/api/oauth2/token")!)
            request.httpMethod = "POST"
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.httpBody = Self.formBody([
                "client_id": clientID,
                "grant_type": "authorization_code",
                "code": code,
                "redirect_uri": redirectURI,
                "code_verifier": verifier
            ])
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                throw AuthError.tokenExchangeFailed
            }
            let tokens = try JSONDecoder().decode(DiscordTokenResponse.self, from: data)
            save(tokens)
            profile = try await fetchProfile(accessToken: tokens.access_token)
        } catch {
            errorMessage = "Discord authentication failed: \(error.localizedDescription)"
            signOutLocally()
        }
    }

    private func refreshAccessToken(_ refreshToken: String) async throws -> DiscordTokenResponse {
        var request = URLRequest(url: URL(string: "https://discord.com/api/oauth2/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Self.formBody([
            "client_id": clientID,
            "grant_type": "refresh_token",
            "refresh_token": refreshToken
        ])
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw AuthError.tokenRefreshFailed
        }
        return try JSONDecoder().decode(DiscordTokenResponse.self, from: data)
    }

    private func fetchProfile(accessToken: String) async throws -> DiscordProfile {
        var request = URLRequest(url: apiBase.appendingPathComponent("users/@me"))
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw AuthError.profileRequestFailed
        }
        return try JSONDecoder().decode(DiscordProfile.self, from: data)
    }

    private func save(_ tokens: DiscordTokenResponse) {
        Keychain.save(tokens.access_token, for: accessTokenKey)
        if let refresh = tokens.refresh_token { Keychain.save(refresh, for: refreshTokenKey) }
    }

    private func signOutLocally() {
        profile = nil
        Keychain.delete(accessTokenKey)
        Keychain.delete(refreshTokenKey)
    }

    private func clearPendingAuth() {
        codeVerifier = nil
        expectedState = nil
    }

    private static func randomURLSafeString(byteCount: Int) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private static func base64URL(_ digest: SHA256.Digest) -> String {
        Data(digest).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private static func formBody(_ values: [String: String]) -> Data {
        var components = URLComponents()
        components.queryItems = values.keys.sorted().map { URLQueryItem(name: $0, value: values[$0]) }
        return Data((components.percentEncodedQuery ?? "").utf8)
    }

    enum AuthError: LocalizedError {
        case invalidAuthorizationURL, tokenExchangeFailed, tokenRefreshFailed, profileRequestFailed
        var errorDescription: String? {
            switch self {
            case .invalidAuthorizationURL: "The authorization URL is invalid."
            case .tokenExchangeFailed: "Discord rejected the authorization code."
            case .tokenRefreshFailed: "The Discord session expired. Sign in again."
            case .profileRequestFailed: "Could not retrieve your Discord profile."
            }
        }
    }
}

private struct DiscordTokenResponse: Decodable {
    let access_token: String
    let token_type: String
    let expires_in: Int
    let refresh_token: String?
    let scope: String
}

private enum Keychain {
    static func save(_ value: String, for key: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    static func read(_ key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(_ key: String) {
        SecItemDelete([
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ] as CFDictionary)
    }
}
