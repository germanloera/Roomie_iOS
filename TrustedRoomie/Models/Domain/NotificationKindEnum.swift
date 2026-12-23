//
//  NotificationKindEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum NotificationKindEnum: String, Codable, CaseIterable, Sendable {
    case chat = "chat"
    case invite = "invite"
    case reject = "reject"
    case pay = "pay"
    case task = "task"
    case cost = "cost"
    case exit = "exit"
    case event = "event"
    case review = "review"
    case incident = "incident"
    case general = "general"
}
