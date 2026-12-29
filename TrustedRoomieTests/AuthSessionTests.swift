//
//  AuthSessionTests.swift
//  TrustedRoomieTests
//

import Combine
import Foundation
import Supabase
import Testing
@testable import TrustedRoomie

/// `AuthRepositoryImpl` real contra un servidor simulado.
@MainActor
struct AuthSessionTests {
    @Test func theSessionLoadsWhenSigningInButNotWhenRenewingTheToken() async throws {
        URLProtocol.registerClass(StubServer.self)
        defer { URLProtocol.unregisterClass(StubServer.self) }

        let provider = SupabaseProvider(configProvider: StubConfig())
        let client = await provider.awaitClient()
        try await client.auth.signOut(scope: .local) // El llavero conserva la sesión de una ejecución interrumpida.

        let auth = AuthRepositoryImpl(
            supabase: provider,
            repo: SupabaseRepository(provider: provider, persistence: PersistenceRepository(isStoredInMemoryOnly: true))
        )
        var states: [String] = []
        let observation = auth.sessionPublisher.receive(on: DispatchQueue.main).sink { session in
            switch session {
            case .loading: states.append("loading")
            case .guest: states.append("guest")
            case .authenticated(_, _, let user): states.append(user.name)
            case .anonymous, .error: states.append("otro")
            }
        }
        defer { observation.cancel() }
        #expect(await eventually { states.last == "guest" })

        states = []
        guard case .success = await auth.signIn(email: "ana@correo.com", password: "x") else {
            Issue.record("No se pudo iniciar sesión")
            return
        }
        #expect(await eventually { states.last == "Ana" })
        #expect(states == ["loading", "Ana"])

        states = []
        try await client.auth.refreshSession()
        #expect(await eventually { !states.isEmpty })
        #expect(states == ["Ana"])

        try await client.auth.signOut(scope: .local)
        #expect(await eventually { states.last == "guest" })
    }
}

private struct StubConfig: SupabaseConfigProvider {
    func getConfig() async throws -> SupabaseConfig {
        SupabaseConfig(url: "https://\(StubServer.host)", key: "clave", schema: "roomies")
    }
}

/// Responde a Auth y a la tabla `users`. Solo atiende a su propio dominio.
nonisolated private final class StubServer: URLProtocol {
    static let host = "auth-session-tests.invalid"

    override class func canInit(with request: URLRequest) -> Bool { request.url?.host == host }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let id = "11111111-1111-1111-1111-111111111111"
        let date = "2026-12-01T00:00:00Z"
        let body = switch request.url?.lastPathComponent {
        case "token":
            """
            {"access_token":"a","token_type":"bearer","expires_in":3600,"refresh_token":"r",
             "expires_at":\(Date.now.timeIntervalSince1970 + 3600),
             "user":{"id":"\(id)","aud":"authenticated","email":"ana@correo.com","app_metadata":{},
                     "user_metadata":{},"created_at":"\(date)","updated_at":"\(date)","is_anonymous":false}}
            """
        case "users":
            #"{"id":"\#(id)","email":"ana@correo.com","name":"Ana","role":"REGISTERED","created_at":"\#(date)"}"#
        default: "{}"
        }
        guard let url = request.url,
              let response = HTTPURLResponse(
                url: url, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "application/json"]
              ) else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
