//
//  User.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation

/// Entidad de usuario correspondiente a la tabla `users` en Supabase.
nonisolated public struct User: Codable, Identifiable, Hashable, Sendable {
    public var id: String?
    public var email: String
    public var passwordHash: String?
    public var name: String
    public var nickname: String?
    public var phone: String?
    public var role: UserRole
    public var verified: Bool
    public var contactVisible: Bool
    public var pushNotificationsEnabled: Bool
    public var emailNotificationsEnabled: Bool
    public var createdAt: String
    public var updatedAt: String

    /// Nickname si no está vacío; en caso contrario, el nombre.
    public var displayName: String {
        let trimmed = (nickname ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? name : trimmed
    }

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case passwordHash = "password_hash"
        case name
        case nickname
        case phone
        case role
        case verified
        case contactVisible = "contact_visible"
        case pushNotificationsEnabled = "push_notifications_enabled"
        case emailNotificationsEnabled = "email_notifications_enabled"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String? = nil,
        email: String = "",
        passwordHash: String? = nil,
        name: String = "",
        nickname: String? = nil,
        phone: String? = nil,
        role: UserRole = .new,
        verified: Bool = false,
        contactVisible: Bool = false,
        pushNotificationsEnabled: Bool = true,
        emailNotificationsEnabled: Bool = true,
        createdAt: String = "",
        updatedAt: String = ""
    ) {
        self.id = id
        self.email = email
        self.passwordHash = passwordHash
        self.name = name
        self.nickname = nickname
        self.phone = phone
        self.role = role
        self.verified = verified
        self.contactVisible = contactVisible
        self.pushNotificationsEnabled = pushNotificationsEnabled
        self.emailNotificationsEnabled = emailNotificationsEnabled
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(String.self, forKey: .id)
        self.email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
        self.passwordHash = try container.decodeIfPresent(String.self, forKey: .passwordHash)
        self.name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        self.nickname = try container.decodeIfPresent(String.self, forKey: .nickname)
        self.phone = try container.decodeIfPresent(String.self, forKey: .phone)
        self.role = try container.decodeIfPresent(UserRole.self, forKey: .role) ?? .new
        self.verified = try container.decodeIfPresent(Bool.self, forKey: .verified) ?? false
        self.contactVisible = try container.decodeIfPresent(Bool.self, forKey: .contactVisible) ?? false
        self.pushNotificationsEnabled = try container.decodeIfPresent(Bool.self, forKey: .pushNotificationsEnabled) ?? true
        self.emailNotificationsEnabled = try container.decodeIfPresent(Bool.self, forKey: .emailNotificationsEnabled) ?? true
        self.createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt) ?? ""
        self.updatedAt = try container.decodeIfPresent(String.self, forKey: .updatedAt) ?? ""
    }

    public func copy(
        id: String? = nil,
        email: String? = nil,
        passwordHash: String? = nil,
        name: String? = nil,
        nickname: String? = nil,
        phone: String? = nil,
        role: UserRole? = nil,
        verified: Bool? = nil,
        contactVisible: Bool? = nil,
        pushNotificationsEnabled: Bool? = nil,
        emailNotificationsEnabled: Bool? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) -> User {
        User(
            id: id ?? self.id,
            email: email ?? self.email,
            passwordHash: passwordHash ?? self.passwordHash,
            name: name ?? self.name,
            nickname: nickname ?? self.nickname,
            phone: phone ?? self.phone,
            role: role ?? self.role,
            verified: verified ?? self.verified,
            contactVisible: contactVisible ?? self.contactVisible,
            pushNotificationsEnabled: pushNotificationsEnabled ?? self.pushNotificationsEnabled,
            emailNotificationsEnabled: emailNotificationsEnabled ?? self.emailNotificationsEnabled,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt
        )
    }
}
