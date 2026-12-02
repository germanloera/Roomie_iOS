//
//  PersistencePolicy.swift
//  TrustedRoomie
//

import Foundation

/// Define cómo se obtienen los datos y si la respuesta de base de datos debe guardarse localmente.
nonisolated public enum PersistencePolicy: Sendable, Equatable {
    /// Consulta siempre la fuente remota (base de datos). El parámetro `saveLocally`
    /// permite decidir explícitamente si el resultado recibido se guarda en persistencia local.
    case remoteOnly(saveLocally: Bool = false)

    /// Intenta leer primero de persistencia local; si el dato no existe localmente,
    /// recarga desde la base de datos y decide con `saveOnRemoteFetch` si guardarlo o no.
    case cacheFirst(saveOnRemoteFetch: Bool = true)

    /// Lee únicamente de persistencia local sin consultar la base de datos.
    case cacheOnly
}
