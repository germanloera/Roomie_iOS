//
//  ListingFormTests.swift
//  TrustedRoomieTests
//

import CoreLocation
import Foundation
import Testing
@testable import TrustedRoomie

@MainActor
struct ListingFormTests {
    private let server = FakeSupabaseRepository()
    private let suggestions = ["WiFi", "Lavadora", "Terraza"]

    init() {
        server.currentUser = User(id: "user-1", role: .leaseholder)
        server.occupancy = HouseOccupant(id: "o", propertyId: "p", userId: "user-1", role: .leaseholder)
        server.listingRow = Listing(id: "l", propertyId: "p", titularUserId: "user-1", title: "Cuarto", price: 6500, roomsCount: 4)
        server.propertyRow = Property(id: "p", titularUserId: "user-1", name: "Cuarto", exactAddress: "Calle 5",
                                      zone: "Centro", city: "Chetumal", latitude: 1, longitude: 2)
        server.photos = [ListingPhoto(id: "1", photoUrl: "https://a/1"), ListingPhoto(id: "2", photoUrl: "https://a/2")]
        server.services = [ListingSharedService(id: "s", listingId: "l", name: "Internet", amount: 450)]
        // En desorden y con otra escritura, como puede venir de la base.
        server.amenities = ["Bicicletero", " \(ListingSuggestions.amenities[0].lowercased())"].map { ListingAmenity(name: $0) }
        server.rules = [ListingRule(ruleText: "Regla propia", displayOrder: 1)]
        server.places = [ListingNearbyPlace(placeDescription: ListingSuggestions.places[0])]
    }

    private func makeModel() -> ListingViewModel {
        ListingViewModel(supabaseRepository: server, authRepository: FakeAuthRepository(), photoFiles: FakePhotoFiles(),
                         geocode: { _ in CLLocationCoordinate2D(latitude: 18.5, longitude: -88.3) })
    }

    private func makeEditing() async -> ListingViewModel {
        let vm = makeModel()
        await vm.startEditing(id: "l")
        return vm
    }

    // MARK: - Campos obligatorios

    @Test("Un formulario nuevo no trae lugares y le faltan todos los campos, en orden")
    func emptyForm() {
        let vm = makeModel()
        #expect(vm.listing.roomsCount == 0)
        #expect(vm.missingFields == [.title, .price, .rooms, .zone, .address, .city])
        #expect(Listing().roomsCount == 3)
    }

    @Test("Un anuncio cargado conserva sus lugares y está completo")
    func loadedForm() async {
        let vm = await makeEditing()
        #expect(vm.listing.roomsCount == 4 && vm.missingFields.isEmpty)
    }

    @Test("Los espacios cuentan como vacío")
    func blankFields() async {
        let vm = await makeEditing()
        vm.listing.title = "  "
        vm.property.zone = "\n"
        vm.property.exactAddress = " "
        vm.property.city = "\t"
        #expect(vm.missingFields == [.title, .zone, .address, .city])
    }

    @Test("El precio debe ser mayor que 0 y los lugares, de 1 a 99", arguments: [
        (0, 1, [.price]), (0.5, 1, []), (1, 0, [.rooms]), (1, 99, []), (1, 100, [.rooms])
    ] as [(Double, Int, [RequiredField])])
    func numbers(price: Double, rooms: Int, missing: [RequiredField]) async {
        let vm = await makeEditing()
        vm.listing.price = price
        vm.listing.roomsCount = rooms
        #expect(vm.missingFields == missing)
    }

    @Test("En lugares solo se pueden escribir dos dígitos")
    func roomsFormat() {
        let format = InputFormat.number(allowDecimals: false, maxDigits: 2)
        #expect(format.sanitizeToRaw("100") == "10" && format.sanitizeToRaw("2.5a") == "25" && format.sanitizeToRaw("-3") == "3")
        #expect(InputFormat.number(allowDecimals: false).sanitizeToRaw("100") == "100")
    }

    // MARK: - Cambios sin guardar

    @Test("No hay cambios al empezar ni al terminar de cargar")
    func noChanges() async {
        #expect(!makeModel().hasUnsavedChanges)
        let vm = await makeEditing()
        #expect(vm.isFormReady && !vm.hasUnsavedChanges)
    }

    @Test("Cada cambio se detecta y desaparece al regresar al valor original")
    func changes() async {
        let edits: [(String, (ListingViewModel) -> Void)] = [
            ("título", { $0.listing.title = "Otro" }),
            ("descripción", { $0.listing.sizeDescription = "Otra" }),
            ("precio", { $0.listing.price = 1 }),
            ("lugares", { $0.listing.roomsCount = 1 }),
            ("visibilidad", { $0.listing.status = .oculto }),
            ("código postal", { $0.property.zip = "06700" }),
            ("dirección 2", { $0.property.address2 = "4" }),
            ("servicio", { $0.services[0].amount = 1 }),
            ("amenidad", { $0.amenities.append(ListingAmenity(name: "Alberca")) }),
            ("regla", { $0.rules = [] }),
            ("lugar", { $0.places = [] })
        ]
        let vm = await makeEditing()
        let (listing, property, services) = (vm.listing, vm.property, vm.services)
        let (amenities, rules, places) = (vm.amenities, vm.rules, vm.places)
        for (name, edit) in edits {
            edit(vm)
            #expect(vm.hasUnsavedChanges, "\(name)")
            (vm.listing, vm.property, vm.services) = (listing, property, services)
            (vm.amenities, vm.rules, vm.places) = (amenities, rules, places)
            #expect(!vm.hasUnsavedChanges, "\(name)")
        }
        vm.makeCover("https://a/2")
        #expect(vm.hasUnsavedChanges)
        vm.makeCover("https://a/1")
        #expect(!vm.hasUnsavedChanges)
    }

    @Test("Marcar y desmarcar una sugerencia, los ids y las coordenadas no cuentan como cambio")
    func notChanges() async {
        let vm = await makeEditing()
        let all = ListingSuggestions.amenities
        let names = ListingSuggestions.merge(
            picked: ListingSuggestions.picked(from: vm.amenities.map(\.name), suggestions: all),
            custom: ListingSuggestions.custom(from: vm.amenities.map(\.name), suggestions: all),
            suggestions: all
        )
        vm.amenities = names.map { ListingAmenity(name: $0) }
        vm.services[0].id = "otro"
        vm.property.latitude = 50
        vm.listing.updatedAt = "hoy"
        #expect(!vm.hasUnsavedChanges)
    }

    @Test("Si solo falla el paso a titular, el contenido ya guardado no se puede descartar")
    func savedContent() async {
        server.occupancy = nil
        server.failingWrite = "occupant"
        let vm = await makeEditing()
        vm.listing.title = "Otro"
        await vm.saveChanges(router: nil)
        #expect(vm.errorMessage != nil && !vm.hasUnsavedChanges)
    }

    // MARK: - Sugerencias

    @Test("Lo guardado se separa sin distinguir mayúsculas ni espacios a los lados")
    func split() {
        let items = [" wifi ", "TERRAZA", "Bicicletero", "Terraza amplia"]
        #expect(ListingSuggestions.picked(from: items, suggestions: suggestions) == ["WiFi", "Terraza"])
        #expect(ListingSuggestions.custom(from: items, suggestions: suggestions) == ["Bicicletero", "Terraza amplia"])
    }

    @Test("Al unir no quedan vacíos ni repetidos")
    func merge() {
        let merged = ListingSuggestions.merge(picked: ["Terraza", "WiFi"], custom: ["wifi", " Roof ", "roof", "  "], suggestions: suggestions)
        #expect(merged == ["WiFi", "Terraza", "Roof"])
    }

    @Test("Modificar sin tocar las listas no las reescribe")
    func untouchedLists() async {
        let vm = await makeEditing()
        vm.listing.title = "Otro"
        await vm.saveChanges(router: nil)
        #expect(vm.errorMessage == nil)
        #expect(server.writes == ["update property", "update listing"])
    }

    // MARK: - Anuncio lleno

    @Test("Solo está lleno con 0 lugares libres, y la tarjeta muestra los libres y no el total", arguments: [
        (#""available_spots":0,"#, true, L10n.Listing.availableSpots(0)),
        (#""available_spots":2,"#, false, L10n.Listing.availableSpots(2)),
        ("", false, "")
    ])
    func availableSpots(field: String, isFull: Bool, text: String) throws {
        let json = #"{"id":"l",\#(field)"rooms_count":5,"status":"oculto"}"#
        let listing = try JSONDecoder().decode(ListingWithProperty.self, from: Data(json.utf8))
        #expect(listing.isFull == isFull)
        #expect(listing.cardItem.roommateCount == text)
    }

    @Test("Guardar un anuncio lleno conserva lo que eligió el titular", arguments: [ListingStatusEnum.disponible, .oculto])
    func fullListing(chosen: ListingStatusEnum) async {
        server.listing = ListingWithProperty(id: "l", status: .oculto, availableSpots: 0)
        let vm = await makeEditing()
        #expect(vm.isFull && vm.listing.status == .disponible && !vm.hasUnsavedChanges)
        vm.listing.title = "Otro"
        vm.listing.status = chosen
        await vm.saveChanges(router: nil)
        #expect(server.savedListing?.status == chosen)
    }

    @Test("Si no se sabe cuántos lugares quedan, el formulario abre igual")
    func unknownSpots() async {
        server.listing = nil
        let vm = await makeEditing()
        #expect(vm.isFormReady && !vm.isFull)
    }

    // MARK: - Mis anuncios

    @Test("Solo se cuentan los visibles y una recarga fallida conserva lo cargado")
    func ownListings() async {
        server.ownListings = [ListingStatusEnum.disponible, .oculto, .pendiente, .disponible].enumerated().map {
            ListingWithProperty(id: "\($0)", status: $1)
        }
        let vm = ManageListingViewModel(repository: server)
        #expect(vm.publishedCount == nil)
        await vm.load(userId: "USER-1")
        #expect(vm.publishedCount == 2 && !vm.loadFailed)

        server.ownListings = nil
        await vm.load(userId: "USER-1")
        #expect(vm.loadFailed && vm.listings?.count == 4)
    }
}
