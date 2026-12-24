//
//  Timeout.swift
//  TrustedRoomie
//

import Foundation

/// La operación no terminó dentro del límite.
struct TimeoutError: LocalizedError {
    var errorDescription: String? { String(localized: "error.timeout") }
}

/// Ejecuta `operation` con un límite de tiempo.
///
/// Devuelve el control en cuanto se agota, aunque la operación no atienda la cancelación (los
/// callbacks de Firebase o `awaitClient()`). Un `TaskGroup` esperaría a que terminara.
@MainActor
func withTimeout<T: Sendable>(
    _ limit: Duration,
    operation: @escaping @MainActor @Sendable () async throws -> T
) async throws -> T {
    let race = TimeoutRace<T>()
    return try await withTaskCancellationHandler {
        try await withCheckedThrowingContinuation { continuation in
            race.start(continuation, limit: limit, operation: operation)
        }
    } onCancel: {
        Task { @MainActor in race.finish(.failure(CancellationError())) }
    }
}

/// Entrega solo el primer resultado y cancela lo que quede.
@MainActor
private final class TimeoutRace<T: Sendable> {
    private var continuation: CheckedContinuation<T, any Error>?
    private var tasks: [Task<Void, Never>] = []

    func start(
        _ continuation: CheckedContinuation<T, any Error>,
        limit: Duration,
        operation: @escaping @MainActor @Sendable () async throws -> T
    ) {
        self.continuation = continuation
        tasks = [
            Task {
                do {
                    finish(.success(try await operation()))
                } catch {
                    finish(.failure(error))
                }
            },
            Task {
                do {
                    try await Task.sleep(for: limit)
                    finish(.failure(TimeoutError()))
                } catch {
                    // Ya hubo un resultado
                }
            }
        ]
    }

    func finish(_ result: Result<T, any Error>) {
        guard let continuation else { return }
        self.continuation = nil
        tasks.forEach { $0.cancel() }
        tasks = []
        continuation.resume(with: result)
    }
}
