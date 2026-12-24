//
//  FlagsmithService.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation
import FlagsmithClient

/// Contrato para el servicio de obtención de feature flags y configuración remota.
public protocol FlagsmithService: Sendable {
    /// Inicializa la configuración de Flagsmith si fuera necesario.
    func initialize() async
    /// Retorna el valor de un flag remoto como String de forma asíncrona.
    func getString(_ key: String) async throws -> String?
    /// Indica si el flag está activado, o nil si no existe en Flagsmith.
    func isEnabled(_ key: String) async throws -> Bool?
}

/// Flags de funciones. Los nombres deben coincidir con los de Flagsmith.
public enum FeatureFlag {
    /// Muestra la dirección exacta en el detalle de un anuncio. Si no se recibe, se muestra.
    public static let showExactAddress = "show_exact_address"
}

/// Implementación del servicio utilizando el SDK oficial FlagsmithClient.
public final class FlagsmithServiceImpl: FlagsmithService, @unchecked Sendable {
    public static let shared = FlagsmithServiceImpl()

    private let environmentKey: String
    private let environmentUrl: String

    public nonisolated init(
        environmentKey: String = AppRemoteConfigConstants.flagsmithEnvironmentKey,
        environmentUrl: String = AppRemoteConfigConstants.flagsmithBaseURL
    ) {
        self.environmentKey = environmentKey
        self.environmentUrl = environmentUrl
    }

    public func initialize() async {
        if !environmentKey.isEmpty {
            Flagsmith.shared.apiKey = environmentKey
        }
        if !environmentUrl.isEmpty, let url = URL(string: environmentUrl) {
            Flagsmith.shared.baseURL = url
        }
    }

    public func isEnabled(_ key: String) async throws -> Bool? {
        await initialize()

        // `hasFeatureFlag` responde false tanto si está apagado como si no existe.
        return try await withCheckedThrowingContinuation { continuation in
            Flagsmith.shared.getFeatureFlags { result in
                continuation.resume(with: result.map { flags in
                    flags.first { $0.feature.name == key }?.enabled
                })
            }
        }
    }

    public func getString(_ key: String) async throws -> String? {
        await initialize()

        return try await withCheckedThrowingContinuation { continuation in
            Flagsmith.shared.getValueForFeature(withID: key) { result in
                switch result {
                case .success(let typedValue):
                    if let value = typedValue, value != .null {
                        continuation.resume(returning: value.stringValue)
                    } else {
                        continuation.resume(returning: nil)
                    }
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
