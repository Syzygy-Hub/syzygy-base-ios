import Foundation
import SyzygyFoundation
import SyzygyServices

/// Signs in and out against the auth endpoints and hands the tokens to `SyzygyAuthProvider`.
nonisolated final class AuthRepository: Sendable {

    let mode: AuthMode
    private let provider: SyzygyAuthProvider
    private let network: any NetworkClientProtocol
    private let crashReporter: any CrashReporter

    init(
        mode: AuthMode,
        provider: SyzygyAuthProvider,
        network: any NetworkClientProtocol,
        crashReporter: any CrashReporter
    ) {
        self.mode = mode
        self.provider = provider
        self.network = network
        self.crashReporter = crashReporter
    }

    /// `POST /auth/login`. Throws `AuthError`.
    func login(email: String, password: String) async throws {
        guard let url = mode.url(for: "auth/login") else { throw AuthError.notConfigured }
        do {
            let body = try JSONEncoder().encode(LoginBody(email: email, password: password))
            let response = try await network.execute(NetworkRequest(
                url: url,
                method: .post,
                headers: ["Content-Type": "application/json", "Accept": "application/json"],
                body: body
            ))
            guard response.isSuccess else { throw Self.error(status: response.statusCode) }
            let tokens = try JSONDecoder().decode(TokenBody.self, from: response.data)
            provider.authenticate(token: tokens.authToken)
            await provider.waitForPendingWrites()
        } catch let error as AuthError {
            throw error
        } catch let error as NetworkServiceError {
            if let status = error.statusCode { throw Self.error(status: status) }
            throw [.networkUnavailable, .timeout].contains(error.code) ? AuthError.offline : AuthError.server
        } catch {
            crashReporter.recordError(error, metadata: ["operation": "login"])
            throw AuthError.server
        }
    }

    /// Signs out locally at once, then tells the server (`POST /auth/logout`, best effort).
    func logout() async {
        let token = provider.state.token
        provider.signOut()
        await provider.waitForPendingWrites()
        guard let token, let url = mode.url(for: "auth/logout") else { return }
        // Failure is ignored: the local session is already gone.
        _ = try? await network.execute(NetworkRequest(
            url: url,
            method: .post,
            headers: ["Authorization": "Bearer \(token.accessToken)"],
            timeoutSeconds: 10
        ))
    }

    private static func error(status: Int) -> AuthError {
        [400, 401, 403].contains(status) ? .invalidCredentials : .server
    }
}

nonisolated private struct LoginBody: Encodable {
    let email: String
    let password: String
}

nonisolated private struct TokenBody: Decodable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Double

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
    }

    var authToken: AuthToken {
        let now = SyzygyTimestamp.now().millisecondsSinceEpoch
        return AuthToken(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresAt: SyzygyTimestamp(millisecondsSinceEpoch: now + Int64(expiresIn * 1000))
        )
    }
}
