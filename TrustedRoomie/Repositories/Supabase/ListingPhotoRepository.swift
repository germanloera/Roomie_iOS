//
//  ListingPhotoRepository.swift
//  TrustedRoomie
//

import Foundation
import ImageIO
import Supabase
import UniformTypeIdentifiers

/// Archivos de las fotos de un anuncio. Es un protocolo para poder sustituirlo en pruebas.
public protocol ListingPhotoRepository: Sendable {
    /// Sube el JPEG local en `fileUrl` y devuelve su URL pública.
    func upload(userId: String, listingId: String, fileUrl: String) async throws -> String

    /// Borra los archivos del anuncio que no están en `keepUrls`.
    func removeUnused(userId: String, listingId: String, keepUrls: [String]) async throws
}

nonisolated public struct ListingPhotoRepositoryImpl: ListingPhotoRepository {
    private let provider: SupabaseProvider

    public init(provider: SupabaseProvider = .shared) {
        self.provider = provider
    }

    public func upload(userId: String, listingId: String, fileUrl: String) async throws -> String {
        guard let file = URL(string: fileUrl) else { throw URLError(.badURL) }
        let data = try await Task.detached { try Data(contentsOf: file) }.value
        let bucket = await bucket()
        let path = "\(Self.folder(userId, listingId))/\(UUID().uuidString.lowercased()).jpg"
        try await bucket.upload(path, data: data, options: FileOptions(contentType: "image/jpeg"))
        return try bucket.getPublicURL(path: path).absoluteString
    }

    public func removeUnused(userId: String, listingId: String, keepUrls: [String]) async throws {
        let bucket = await bucket()
        let folder = Self.folder(userId, listingId)
        let unused = try await bucket.list(path: folder)
            .map { "\(folder)/\($0.name)" }
            .filter { path in try !keepUrls.contains(bucket.getPublicURL(path: path).absoluteString) }
        if !unused.isEmpty { _ = try await bucket.remove(paths: unused) }
    }

    private func bucket() async -> StorageFileApi {
        await provider.awaitClient().storage.from("listing-photos")
    }

    /// La política del bucket compara la carpeta con `auth.uid()`, que va en minúsculas.
    private static func folder(_ userId: String, _ listingId: String) -> String {
        "\(userId)/\(listingId)".lowercased()
    }
}

/// Convierte la foto elegida (HEIC, PNG…) al JPEG que acepta el bucket.
nonisolated enum ListingPhotoConverter {
    struct UnreadableImage: Error {}

    /// Lado mayor de 1600 px y rotación ya aplicada. Solo se copian los píxeles, así que se pierde la ubicación GPS.
    static func jpeg(from data: Data) throws -> Data {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600
        ]
        let output = NSMutableData()
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              // Sin leer antes las propiedades, ImageIO ignora la rotación de los PNG.
              CGImageSourceCopyPropertiesAtIndex(source, 0, nil) != nil,
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil)
        else { throw UnreadableImage() }

        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw UnreadableImage() }
        return output as Data
    }

    /// Guarda el JPEG en un archivo temporal y devuelve su URL. Trabaja fuera del hilo principal.
    static func temporaryFile(from data: Data) async throws -> String {
        try await Task.detached(priority: .userInitiated) {
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("listing_\(UUID().uuidString).jpg")
            try jpeg(from: data).write(to: file, options: .atomic)
            return file.absoluteString
        }.value
    }
}
