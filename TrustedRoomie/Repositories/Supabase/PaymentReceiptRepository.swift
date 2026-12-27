//
//  PaymentReceiptRepository.swift
//  TrustedRoomie
//

import Foundation
import Supabase

/// Comprobantes de pago. El bucket es privado: solo los ven quien pagó y el titular.
/// Es un protocolo para poder sustituirlo en pruebas.
public protocol PaymentReceiptRepository: Sendable {
    /// Sube el JPEG a `path`. Repetir la subida con la misma ruta no crea otra copia.
    func upload(_ jpeg: Data, path: String) async throws

    /// Enlace temporal para ver el comprobante guardado en `path`.
    func viewUrl(path: String) async throws -> URL
}

nonisolated public struct PaymentReceiptRepositoryImpl: PaymentReceiptRepository {
    private let provider: SupabaseProvider

    public init(provider: SupabaseProvider = .shared) {
        self.provider = provider
    }

    public func upload(_ jpeg: Data, path: String) async throws {
        do {
            try await bucket().upload(path, data: jpeg, options: FileOptions(contentType: "image/jpeg"))
        } catch let error as StorageError where error.statusCode == "409" {
            // Ya existe: un intento anterior llegó, pero se perdió la respuesta.
        }
    }

    public func viewUrl(path: String) async throws -> URL {
        // Los datos de prueba guardan una URL completa.
        if path.hasPrefix("http") {
            guard let url = URL(string: path) else { throw URLError(.badURL) }
            return url
        }
        return try await bucket().createSignedURL(path: path, expiresIn: 600)
    }

    private func bucket() async -> StorageFileApi {
        await provider.awaitClient().storage.from("payment-receipts")
    }

    /// Ruta nueva para una foto. El servidor la compara con `auth.uid()`, que va en minúsculas.
    static func newPath(userId: String, shareId: String) -> String {
        "\(userId)/\(shareId)/\(UUID().uuidString).jpg".lowercased()
    }
}
