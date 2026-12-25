// Compiled into debug builds only, so a release build has no demo account.
#if DEBUG
import Foundation
import SyzygyFoundation
import SyzygyServices

/// A fake auth server for trying the template without a backend.
nonisolated struct DemoAuthTransport: NetworkClientProtocol {
    static let email = "demo@syzygy.dev"
    static let password = "demo1234"

    func execute(_ request: NetworkRequest) async throws -> NetworkResponse {
        if request.url.hasSuffix("/auth/login") {
            let body = request.body.flatMap {
                try? JSONSerialization.jsonObject(with: $0) as? [String: String]
            }
            guard body?["email"] == Self.email, body?["password"] == Self.password else {
                throw NetworkServiceError(code: .unauthenticated, message: "HTTP 401", statusCode: 401)
            }
            return try tokens()
        }
        if request.url.hasSuffix("/auth/refresh") {
            return try tokens()
        }
        return NetworkResponse(statusCode: 204, data: Data(), headers: [:])
    }

    func dispose() {}

    private func tokens() throws -> NetworkResponse {
        let data = try JSONSerialization.data(withJSONObject: [
            "access_token": "demo-access-\(UUID().uuidString)",
            "refresh_token": "demo-refresh-\(UUID().uuidString)",
            "expires_in": 3600
        ])
        return NetworkResponse(statusCode: 200, data: data, headers: [:])
    }
}
#endif
