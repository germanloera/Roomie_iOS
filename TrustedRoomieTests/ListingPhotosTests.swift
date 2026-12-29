//
//  ListingPhotosTests.swift
//  TrustedRoomieTests
//

import CoreLocation
import MapKit
import ImageIO
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import TrustedRoomie

@MainActor
final class FakePhotoFiles: ListingPhotoRepository {
    struct Failure: Error {}
    /// Archivos que existen en Storage.
    var stored: [String] = []
    var failingFile: String?
    var failsToRemove = false
    var onRemove: ((String) -> Void)?

    func upload(userId: String, listingId: String, fileUrl: String) async throws -> String {
        if fileUrl == failingFile { throw Failure() }
        let url = "https://bucket/\(userId)/\(listingId)/\(fileUrl)"
        stored.append(url)
        return url
    }

    func removeUnused(userId: String, listingId: String, keepUrls: [String]) async throws {
        onRemove?("\(userId)/\(listingId) \(keepUrls)")
        if failsToRemove { throw Failure() }
        stored.removeAll { !keepUrls.contains($0) }
    }
}

@MainActor
struct ListingPhotosTests {
    private let server = FakeSupabaseRepository()
    private let files = FakePhotoFiles()
    private let auth = FakeAuthRepository()

    init() {
        server.currentUser = User(id: "user-1", role: .leaseholder)
    }

    private func makeModel(geocoded: @escaping () -> Void = {}) -> ListingViewModel {
        let vm = ListingViewModel(supabaseRepository: server, authRepository: auth, photoFiles: files, geocode: { _ in
            geocoded()
            return CLLocationCoordinate2D(latitude: 18.5, longitude: -88.3)
        })
        vm.property.exactAddress = "Calle 5"
        vm.property.city = "Chetumal"
        return vm
    }

    private func prepareEdit() {
        server.listingRow = Listing(id: "l", propertyId: "p", titularUserId: "user-1", title: "Cuarto", price: 6500)
        server.propertyRow = Property(id: "p", titularUserId: "user-1", name: "Cuarto", exactAddress: "Calle 5",
                                      city: "Chetumal", latitude: 1, longitude: 2)
        server.photos = [
            ListingPhoto(id: "1", photoUrl: "https://picsum.photos/1"),
            ListingPhoto(id: "2", photoUrl: "https://picsum.photos/2")
        ]
        server.services = [ListingSharedService(id: "s", listingId: "l", name: "Internet", amount: 450)]
        server.rules = []
        server.places = []
        server.amenities = []
        server.occupancy = HouseOccupant(id: "o", propertyId: "p", userId: "user-1", role: .leaseholder)
    }

    // MARK: - Selección

    @Test("Nunca hay más de 5 fotos")
    func limit() {
        let vm = makeModel()
        vm.addPhotos(["1", "2", "3"])
        vm.addPhotos(["4", "5", "6"])
        #expect(vm.formPhotos == ["1", "2", "3", "4", "5"])
    }

    @Test("La portada pasa al primer lugar y se guarda en orden")
    func coverAndOrder() async {
        let vm = makeModel()
        vm.addPhotos(["1", "2", "3"])
        vm.makeCover("3")
        vm.removePhoto("1")
        #expect(vm.formPhotos == ["3", "2"])

        await vm.saveChanges(router: nil)
        #expect(vm.errorMessage == nil)
        #expect(server.savedPhotos.map(\.displayOrder) == [1, 2])
        #expect(server.savedPhotos.map(\.isCover) == [true, false])
        #expect(server.savedPhotos.map(\.photoUrl) == vm.formPhotos)
        #expect(server.savedPhotos.allSatisfy { !$0.id.isEmpty && !$0.createdAt.isEmpty })
        #expect(server.savedListing?.coverPhotoUrl?.hasSuffix("/3") == true)
    }

    // MARK: - Guardar

    @Test("Si falla una subida no se crea nada, se borra lo subido y se conserva la selección")
    func failedUpload() async {
        let vm = makeModel()
        vm.addPhotos(["1", "2"])
        files.failingFile = "2"
        await vm.saveChanges(router: nil)

        #expect(server.writes.isEmpty && files.stored.isEmpty)
        #expect(vm.formPhotos == ["1", "2"])
        #expect(vm.errorMessage == L10n.string("listing.photos.upload_error"))

        files.failingFile = nil
        await vm.saveChanges(router: nil)
        #expect(vm.errorMessage == nil && files.stored.count == 2)
    }

    @Test("El reintento modifica lo ya insertado", arguments: ["insert listing", "insert listing_photos", "clean listing_photos"])
    func retry(failure: String) async {
        let vm = makeModel()
        vm.addPhotos(["1"])
        server.failingWrite = failure
        await vm.saveChanges(router: nil)
        #expect(vm.errorMessage != nil)

        server.failingWrite = nil
        await vm.saveChanges(router: nil)
        #expect(vm.errorMessage == nil)
        #expect(server.writes.filter { $0 == "insert property" }.count == 1)
        #expect(server.writes.contains("update property"))
        // El primer intento de "insert listing" falló, así que ese sí se repite.
        #expect(server.writes.filter { $0 == "insert listing" }.count == (failure == "insert listing" ? 2 : 1))
        #expect(files.stored == vm.formPhotos)
    }

    @Test("Un error en una lista llega al usuario")
    func listErrors() async {
        let vm = makeModel()
        vm.amenities = [ListingAmenity(name: "Lavadora"), ListingAmenity(name: "  ")]
        server.failingWrite = "insert listing_amenities"
        await vm.saveChanges(router: nil)
        #expect(vm.errorMessage != nil)
    }

    // MARK: - Titular

    @Test("Si falla la ocupación o el rol se avisa, no se cierra la pantalla y el reintento no duplica nada",
          arguments: ["occupant", "role", "rol ignorado"])
    func incompleteTitular(failure: String) async {
        server.currentUser = User(id: "user-1", role: .registered)
        auth.refreshedUser = User(id: "user-1", role: failure == "rol ignorado" ? .registered : .leaseholder)
        server.failingWrite = failure
        let router = NavigationRouter()
        router.navigate(to: "publicar")
        let vm = makeModel()
        vm.addPhotos(["1"])
        await vm.saveChanges(router: router)
        #expect(vm.errorMessage == L10n.string("listing.publish.titular_error"))
        #expect(router.path.count == 1 && !vm.isSaving)
        // El contenido del anuncio no se pierde.
        #expect(server.savedPhotos.count == 1)

        server.failingWrite = nil
        auth.refreshedUser = User(id: "user-1", role: .leaseholder)
        await vm.saveChanges(router: router)
        #expect(vm.errorMessage == nil && router.path.isEmpty)
        #expect(vm.user.role == .leaseholder && server.occupancy?.propertyId == vm.property.id)
        for insert in ["insert property", "insert listing", "insert listing_photos"] {
            #expect(server.writes.filter { $0 == insert }.count == 1)
        }
        #expect(server.writes.filter { $0 == "occupant" }.count == (failure == "occupant" ? 2 : 1))
        // La ocupación siempre va antes que el rol.
        let occupant = server.writes.lastIndex(of: "occupant") ?? .max
        #expect(occupant < server.writes.firstIndex(of: "role") ?? -1)
    }

    @Test("Modificar el anuncio repara a quien quedó sin ocupación o sin rol", arguments: [UserRole.registered, .leaseholder])
    func repair(role: UserRole) async {
        prepareEdit()
        server.occupancy = nil
        server.currentUser = User(id: "user-1", role: role)
        auth.refreshedUser = User(id: "user-1", role: .leaseholder)
        let vm = makeModel()
        await vm.startEditing(id: "l")
        await vm.saveChanges(router: nil)
        #expect(vm.errorMessage == nil && vm.user.role == .leaseholder)
        #expect(server.writes == ["update property", "update listing", "occupant"] + (role == .registered ? ["role"] : []))
    }

    // MARK: - Ubicación

    private func makeLocated(_ location: FakeLocation, _ address: [String: Any]?) -> ListingViewModel {
        let vm = ListingViewModel(supabaseRepository: server, authRepository: auth, locationrepository: location, reverseGeocode: { place in
            address.map { MKPlacemark(coordinate: place.coordinate, addressDictionary: $0) }
        })
        vm.property.exactAddress = "Calle 5"
        vm.property.city = "Chetumal"
        vm.property.zone = "Centro"
        return vm
    }

    @Test("Si falla la ubicación o la dirección se avisa y se conserva lo escrito",
          arguments: ["ubicación", "sin resultado", "sin calle"])
    func locationFails(failure: String) async {
        let location = FakeLocation()
        location.result = failure == "ubicación" ? nil : LocationModel(latitude: 20, longitude: -100)
        location.currentLocation = location.result
        let vm = makeLocated(location, failure == "sin resultado" ? nil : ["City": "Querétaro"])
        vm.getLocationAddress()
        #expect(await eventually { vm.errorMessage != nil })
        #expect(vm.errorMessage == L10n.string("listing.publish.location_error"))
        #expect(vm.property.exactAddress == "Calle 5" && vm.property.city == "Chetumal")
        #expect(vm.property.latitude == nil)
    }

    @Test("Con la dirección encontrada se llena el formulario; lo que no venga se conserva")
    func locationFound() async {
        let location = FakeLocation()
        location.result = LocationModel(latitude: 20, longitude: -100)
        location.currentLocation = location.result
        let vm = makeLocated(location, ["Thoroughfare": "Hidalgo", "SubThoroughfare": "12", "City": "Querétaro"])
        vm.getLocationAddress()
        #expect(await eventually { vm.property.city == "Querétaro" })
        #expect(vm.property.exactAddress == "Hidalgo 12" && vm.property.zone == "Centro")
        #expect(vm.property.latitude == 20 && vm.errorMessage == nil)
    }

    // MARK: - Modificar y eliminar

    @Test("Al modificar solo se reescriben las listas que cambiaron y las filas nuevas van primero")
    func edit() async {
        prepareEdit()
        var searches = 0
        let vm = makeModel { searches += 1 }
        await vm.startEditing(id: "l")
        #expect(vm.isFormReady && vm.formPhotos.count == 2)

        vm.services[0].amount = 500
        await vm.saveChanges(router: nil)
        #expect(server.writes == ["update property", "update listing",
                                  "insert listing_shared_services", "clean listing_shared_services 1"])
        #expect(searches == 0 && vm.property.latitude == 1)

        vm.property.state = "Quintana Roo"
        await vm.saveChanges(router: nil)
        #expect(searches == 1 && vm.property.latitude == 18.5)
    }

    @Test("Si no carga todo el anuncio, el formulario no se muestra")
    func incompleteEdit() async {
        prepareEdit()
        server.rules = nil
        let vm = makeModel()
        await vm.startEditing(id: "l")
        #expect(!vm.isFormReady && vm.loadFailed)

        server.rules = []
        await vm.startEditing(id: "l")
        #expect(vm.isFormReady && !vm.loadFailed)
    }

    @Test("Al eliminar, un fallo en Storage no es un error; un fallo en la base sí")
    func delete() async {
        prepareEdit()
        files.failsToRemove = true
        let vm = makeModel()
        await vm.startEditing(id: "l")

        server.failingWrite = "delete listing"
        await vm.deleteListing(router: nil)
        #expect(vm.errorMessage == L10n.string("listing.delete.error"))

        server.failingWrite = nil
        await vm.deleteListing(router: nil)
        #expect(vm.errorMessage == nil)
    }

    @Test("Solo el titular puede modificar", arguments: [
        ("ABC-1", "abc-1", true), ("abc-1", "abc-2", false), (nil, "abc-1", false), ("abc-1", nil, false)
    ] as [(String?, String?, Bool)])
    func owner(userId: String?, owner: String?, isOwner: Bool) {
        #expect(ListingWithProperty(id: "l", userId: owner).isOwned(by: userId) == isOwner)
    }

    // MARK: - Inicio

    @Test("Sin anuncio, el titular conserva los datos de su propiedad y no se piden invitaciones")
    func homeWithoutListing() async {
        server.occupancy = HouseOccupant(id: "o", propertyId: "p", userId: "user-1", role: .leaseholder)
        auth.current = .authenticated(userId: "USER-1", email: nil, userData: User(id: "user-1"))
        let vm = HomeViewModel(supabaseRepository: server, authRepository: auth)
        vm.startObservingSession()

        #expect(await eventually { vm.hasLoaded && !vm.isLoading })
        #expect(server.calls.contains("payments p"))
        #expect(!server.calls.contains { $0.hasPrefix("invitations") })
    }

    // MARK: - Conversión

    @Test("La foto se reduce, se endereza y pierde el GPS", arguments: [UTType.jpeg, .heic, .png])
    func conversion(type: UTType) throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 2400, height: 1200), format: format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2400, height: 1200))
        }
        let source = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(source, type.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, try #require(image.cgImage), [
            kCGImagePropertyOrientation: 6,
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 18.5, kCGImagePropertyGPSLatitudeRef: "N"]
        ] as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        let original = try #require(CGImageSourceCreateWithData(source as CFData, nil))
        let originalInfo = try #require(CGImageSourceCopyPropertiesAtIndex(original, 0, nil) as? [CFString: Any])
        try #require(originalInfo[kCGImagePropertyOrientation] as? Int == 6 && originalInfo[kCGImagePropertyGPSDictionary] != nil)

        let jpeg = try ListingPhotoConverter.jpeg(from: source as Data)
        let result = try #require(CGImageSourceCreateWithData(jpeg as CFData, nil))
        let info = try #require(CGImageSourceCopyPropertiesAtIndex(result, 0, nil) as? [CFString: Any])
        #expect(CGImageSourceGetType(result) as String? == UTType.jpeg.identifier)
        #expect(info[kCGImagePropertyPixelWidth] as? Int == 800)
        #expect(info[kCGImagePropertyPixelHeight] as? Int == 1600)
        #expect(info[kCGImagePropertyGPSDictionary] == nil)
        #expect((info[kCGImagePropertyOrientation] as? Int ?? 1) == 1)
    }

    @Test("Un archivo que no es imagen se rechaza")
    func unreadable() {
        #expect(throws: ListingPhotoConverter.UnreadableImage.self) {
            try ListingPhotoConverter.jpeg(from: Data("hola".utf8))
        }
    }

    // MARK: - Datos del formulario

    @Test("Corregir un precio con separador de miles no lo cambia de magnitud")
    func thousands() {
        let format = InputFormat.currency()
        #expect(format.sanitizeToRaw("$ 6,500") == "6500")
        #expect(format.sanitizeToRaw("$ 6,5000") == "65000")
        #expect(format.sanitizeToRaw("$ 6,500,") == "6500.")
        #expect(6500.0.inputText == "6500" && 6500.5.inputText == "6500.5" && 0.0.inputText.isEmpty)
    }

    @Test("Una propiedad creada en Android, con columnas en NULL, se lee sin error")
    func propertyWithNulls() throws {
        let json = #"{"id":"p","titular_user_id":"u","name":"Casa","exact_address":"Calle 5","city":"Chetumal","country_code":"MX","zone":null,"address2":null,"state":null,"zip":null,"owner_lives_in_property":true}"#
        let property = try JSONDecoder().decode(Property.self, from: Data(json.utf8))
        #expect(property.state.isEmpty && property.zone.isEmpty && property.city == "Chetumal")
    }

    @Test("Ocultar o mostrar el anuncio se guarda con el formulario", arguments: [ListingStatusEnum.oculto, .disponible])
    func visibility(status: ListingStatusEnum) async {
        prepareEdit()
        let vm = makeModel()
        await vm.startEditing(id: "l")
        vm.listing.status = status
        await vm.saveChanges(router: nil)
        #expect(server.savedListing?.status == status)
    }
}
