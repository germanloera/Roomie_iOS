//
//  ReviewTargetTypeEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum ReviewTargetTypeEnum: String, Codable, CaseIterable, Sendable {
    case titular = "titular"
    case lugar = "lugar"
    case inquilino = "inquilino"
}
