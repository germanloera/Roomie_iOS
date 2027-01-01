//
//  LocalizationTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

@MainActor
struct LocalizationTests {
    private static func strings(_ language: String, table: String = "Localizable") throws -> [String: String] {
        let url = try #require(Bundle.main.url(
            forResource: table, withExtension: "strings", subdirectory: nil, localization: language
        ))
        let data = try Data(contentsOf: url)
        return try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String])
    }

    @Test(arguments: ["Localizable", "InfoPlist"])
    func englishAndSpanishHaveTheSameKeys(table: String) throws {
        let english = try Self.strings("en", table: table)
        let spanish = try Self.strings("es", table: table)

        #expect(!english.isEmpty)
        #expect(Set(english.keys) == Set(spanish.keys))
        #expect(english.values.allSatisfy { !$0.isEmpty })
        #expect(spanish.values.allSatisfy { !$0.isEmpty })
    }

    @Test func eachLanguageHasItsOwnText() throws {
        let english = try Self.strings("en")
        let spanish = try Self.strings("es")

        #expect(english["listing.publish.zip"] == "ZIP code")
        #expect(spanish["listing.publish.zip"] == "Código postal")
        #expect(english["incident.category.accident"] == "Accident")
        #expect(spanish["incident.category.accident"] == "Accidente")
    }

    /// Los `rawValue` se guardan en la base: traducir la etiqueta no debe cambiarlos.
    @Test func databaseValuesAreNotTranslated() {
        #expect(IncidentCategoryEnum.allCases.map(\.rawValue) == ["Accidente", "Multa", "Mantenimiento", "Servicio nuevo"])
        #expect(LeaveReason.allCases.map(\.rawValue) == ["Cambio de ciudad", "Trabajo", "Fin de contrato", "Convivencia", "Otro"])
        #expect(UserRole.leaseholder.rawValue == "LEASEHOLDER")
        #expect(ListingStatusEnum.oculto.rawValue == "oculto")
    }

    @Test(arguments: [
        ("es", 1, "1 lugar disponible"), ("es", 2, "2 lugares disponibles"),
        ("en", 1, "1 spot available"), ("en", 2, "2 spots available")
    ])
    func availableSpotsPlural(language: String, count: Int, text: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        #expect(String(localized: "listing.available_spots \(count)", bundle: bundle, locale: Locale(identifier: language)) == text)
    }

    /// Si falta una clave, se mostraría la clave misma (con puntos) en lugar del texto.
    @Test func labelsResolveToText() {
        let labels = IncidentCategoryEnum.allCases.map(\.label)
            + LeaveReason.allCases.map(\.label)
            + [UserRole.new, .registered, .tenant, .leaseholder].map(\.label)
            + [ListingStatusEnum.disponible, .pendiente, .oculto].map(\.label)
            + ColorMode.allCases.map(\.label)

        #expect(labels.allSatisfy { !$0.isEmpty && !$0.contains(".") })
    }

    @Test func interpolatedTextKeepsItsValuesInOrder() throws {
        let review = L10n.Listing.reviewAuthor("Ana", about: "Luis")
        #expect(review.hasPrefix("Ana") && review.hasSuffix("Luis"))

        let zone = L10n.Listing.visibleZone("Condesa")
        #expect(zone.contains("Condesa"))
        #expect(L10n.Listing.visibleZoneNotice(zone).hasPrefix(zone))

        #expect(L10n.Listing.deleteMessage("Cuarto").contains("Cuarto"))
        #expect(L10n.Auth.recoveryConfirmation("a@b.com").contains("a@b.com"))
        #expect(NetworkError.httpError(statusCode: 404).errorDescription?.contains("404") == true)

        let error = LocationError.geocodingFailed("motivo").errorDescription ?? ""
        #expect(error.contains("motivo") && !error.contains("error.location"))
    }
}
