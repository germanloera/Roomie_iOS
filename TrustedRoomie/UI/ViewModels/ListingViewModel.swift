//
//  ListingViewModel.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/1/26.
//

import Foundation
import Observation
import SwiftUI
import Combine
import MapKit
import PhotosUI

/// Lo mínimo para publicar un anuncio, en el orden en que aparece en el formulario.
public enum RequiredField: CaseIterable {
    case title, price, rooms, zone, address, city
}

@Observable
@MainActor
public final class ListingViewModel : ObservableObject{
    
    private let location: any LocationRepositoryProtocol
    private let repository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    private let photoFiles: any ListingPhotoRepository
    private let geocode: (String) async throws -> CLLocationCoordinate2D
    private let reverseGeocode: (CLLocation) async throws -> CLPlacemark?
    private let flags: any FlagsmithService
    private let flagTimeout: Duration
    
    public var property = Property()
    /// Sin lugares, para que quien publica los indique.
    public var listing = Listing(roomsCount: 0)
    public var user = User()
    
    public var  services: [ListingSharedService] = []
    public var rules: [ListingRule] = []
    public var  places: [ListingNearbyPlace] = []
    public var  amenities: [ListingAmenity] = []
    public private(set) var photos: [ListingPhoto] = []
    public private(set) var reviews: [ListingReview] = []
    public private(set) var owner: ListingOwner?
    /// nil hasta saber el valor del flag, para no mostrar la dirección y ocultarla después.
    public private(set) var showsExactAddress: Bool?

    /// Promedio de las reseñas del detalle, o nil si no hay.
    public var averageStars: Double? {
        guard !reviews.isEmpty else { return nil }
        return Double(reviews.reduce(0) { $0 + $1.stars }) / Double(reviews.count)
    }
    
    /// Fotos del formulario: URL remotas o archivos locales por subir. La primera es la portada.
    public private(set) var formPhotos: [String] = []
    public private(set) var isLoadingPhotos = false
    /// `true` cuando el anuncio por modificar terminó de cargar.
    public private(set) var isFormReady = false
    /// Solo para el texto de visibilidad: el estado que se guarda es el de `listing`.
    public private(set) var isFull = false
    public private(set) var loadFailed = false

    // Último estado guardado en la base. El anuncio y la propiedad son nil mientras no se insertan.
    @ObservationIgnored private var storedProperty: Property?
    @ObservationIgnored private var storedListing: Listing?
    @ObservationIgnored private var storedPhotos: [String]? = []
    @ObservationIgnored private var storedAmenities: [String]? = []
    @ObservationIgnored private var storedRules: [String]? = []
    @ObservationIgnored private var storedPlaces: [String]? = []
    @ObservationIgnored private var storedServices: [ListingSharedService]? = []

    /// Contenido con el que empezó el formulario.
    @ObservationIgnored private var originalForm: FormContent?

    public private(set) var isSaving: Bool = false
    public var errorMessage: String?

    /// Sigue en `true` hasta que el detalle desaparece, para que otro toque durante la transición no abra dos chats.
    public private(set) var isContacting = false
    public private(set) var isLocating = false
    public var contactError: String?
    @ObservationIgnored private let contactTaskHolder = TaskHolder()
    
    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared,
        locationrepository : (any LocationRepositoryProtocol)? = nil,
        photoFiles: any ListingPhotoRepository = ListingPhotoRepositoryImpl(),
        geocode: @escaping (String) async throws -> CLLocationCoordinate2D = { try await ListingViewModel.searchCoordinates(address: $0) },
        reverseGeocode: @escaping (CLLocation) async throws -> CLPlacemark? = { try await MKReverseGeocodingRequest(location: $0)?.mapItems.first?.placemark },
        flags: any FlagsmithService = FlagsmithServiceImpl.shared,
        flagTimeout: Duration = .seconds(3)
    ) {
        self.photoFiles = photoFiles
        self.geocode = geocode
        self.reverseGeocode = reverseGeocode
        self.flags = flags
        self.flagTimeout = flagTimeout
        self.repository = supabaseRepository
        self.authRepository = authRepository
        self.location = locationrepository ?? LocationRepository.shared
        originalForm = formContent
        self.getUser()
    }
    
    public func getUser() {
        Task{
            do {
                let user = try await repository.getCurrentUserData()
                self.user = user
            } catch {
                e( error)
                
                
            }
        }
    }
    
    /// Llena la dirección con la ubicación actual. Si falla, avisa y conserva lo escrito.
    public func getLocationAddress(){
        guard !isLocating else { return }
        isLocating = true
        Task{
            defer { isLocating = false }
            do{
                let current = try await location.updateLocation()
                let place = try await reverseGeocode(CLLocation(latitude: current.latitude, longitude: current.longitude))
                guard let place, let street = place.thoroughfare else {
                    throw LocationError.unableToFindLocation("sin dirección")
                }
                property.latitude = current.latitude
                property.longitude = current.longitude
                property.exactAddress = [street, place.subThoroughfare].compactMap { $0 }.joined(separator: " ")
                property.zone = place.subLocality ?? property.zone
                property.zip = place.postalCode ?? property.zip
                property.city = place.locality ?? property.city
                property.state = place.administrativeArea ?? property.state
            }catch{
                e("ListingViewModel -> getLocationAddress", error: error)
                errorMessage = L10n.string("listing.publish.location_error")
            }
        }
    }
    
    func updateSharedServices(items: [ListingSharedService]){
        
        self.services = items
        i(items)
        
    }
    
    func getCoordinates() async throws -> CLLocationCoordinate2D {
        let addressComponents = [
            property.exactAddress,
            property.city,
            property.state
        ]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        guard !addressComponents.isEmpty else {
            throw LocationError.emptyAddress
        }
        
        let countryCode = property.countryCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let fullAddress = (countryCode.isEmpty ? addressComponents : addressComponents + [countryCode])
            .joined(separator: ", ")
        
        return try await geocode(fullAddress)
    }

    public static func searchCoordinates(address: String) async throws -> CLLocationCoordinate2D {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = address
        
        let response = try await MKLocalSearch(request: request).start()
        
        guard let coordinate = response.mapItems.first?.location.coordinate else {
            throw LocationError.geocodingFailed(String(localized: "error.location.no_coordinates"))
        }
        
        return coordinate
    }
}

/// MARK: - Load Listing info
public extension ListingViewModel{
    
    /// MARK: - Load Listing info
    func getSharedServices(id: String) async {
        do {
            let services = try await repository.getSharedServices(id: id)
            self.services = services
        } catch {
            e(error)
        }
        
    }
    
    func getAmenities(id: String) async {
        
        do {
            let amenities = try await repository.getAmenities(id: id)
            self.amenities = amenities
        } catch {
            e(error)
        }
        
    }
    
    func getNearbyPlaces(id: String) async {
        
        do {
            let places = try await repository.getNearbyPlaces(id: id)
            self.places = places
        } catch {
            e(error)
        }
    }
    
    func getRules(id: String)  async {
        
        do {
            let rules = try await repository.getRules(id: id)
            self.rules = rules
        } catch {
            e(error)
        }
        
    }
    
    func getPhotos(id: String) async {
        do {
            self.photos = try await repository.getListingPhotos(id: id)
        } catch {
            e(error)
        }
    }

    func getReviews(propertyId: String) async {
        do {
            let reviews = try await repository.getListingReviews(propertyId: propertyId)
            guard !Task.isCancelled else { return }
            self.reviews = reviews
        } catch {
            e(error)
        }
    }

    func getOwner(propertyId: String) async {
        do {
            let owner = try await repository.getListingOwner(propertyId: propertyId)
            guard !Task.isCancelled else { return }
            self.owner = owner
        } catch {
            e(error)
        }
    }

    /// Solo se oculta si Flagsmith responde que el flag está apagado.
    /// Si no existe, falla o tarda demasiado, la dirección se muestra.
    func getExactAddressFlag() async {
        var enabled: Bool?
        do {
            enabled = try await withTimeout(flagTimeout) { [flags] in
                try await flags.isEnabled(FeatureFlag.showExactAddress)
            }
        } catch {
            e(error)
        }
        guard !Task.isCancelled else { return }
        showsExactAddress = enabled ?? true
    }

    /// Anuncio actualizado, o nil si ya no existe o no se pudo leer.
    func currentListing(id: String) async -> ListingWithProperty? {
        do {
            return try await repository.getListing(id: id)
        } catch {
            e(error)
            return nil
        }
    }

    /// Carga cada sección por separado: si una falla, las demás se muestran igual.
    /// Sin sesión no se piden el titular ni las reseñas (`includeReviews == false`).
    func loadListingInfo(id: String, propertyId: String?, includeReviews: Bool) async {
        if !includeReviews {
            reviews = []
            owner = nil
        }

        async let flag: Void = getExactAddressFlag()
        async let photos: Void = getPhotos(id: id)
        async let services: Void = getSharedServices(id: id)
        async let amenities: Void = getAmenities(id: id)
        async let places: Void = getNearbyPlaces(id: id)
        async let rules: Void = getRules(id: id)
        _ = await (flag, photos, services, amenities, places, rules)

        guard includeReviews, let propertyId, !Task.isCancelled else { return }
        async let owner: Void = getOwner(propertyId: propertyId)
        async let reviews: Void = getReviews(propertyId: propertyId)
        _ = await (owner, reviews)
    }
    
}

// MARK: - Contactar al titular
public extension ListingViewModel{

    /// Abre el chat del anuncio con su titular; el servidor lo crea si no existe.
    func contact(listingId: String, router: NavigationRouter?) {
        guard !isContacting, !listingId.isEmpty else { return }
        isContacting = true
        contactError = nil

        contactTaskHolder.task = Task {
            do {
                let chatId = try await repository.startListingChat(listingId: listingId)
                guard !Task.isCancelled else { return }
                router?.navigate(to: HomeRoute.Messages(chatId: chatId))
            } catch {
                guard !Task.isCancelled else { return }
                e("ListingViewModel -> contact", error: error)
                contactError = (error as? ChatError)?.errorDescription ?? L10n.string("chats.error.contact")
                isContacting = false
            }
        }
    }

    /// Al salir del detalle: si aún no hay respuesta, ya no se abre el chat.
    func endContact() {
        contactTaskHolder.cancel()
        isContacting = false
    }
}

// MARK: - Campos obligatorios y cambios sin guardar
public extension ListingViewModel{

    nonisolated static let roomsRange = 1...99

    var missingFields: [RequiredField] {
        func isBlank(_ text: String?) -> Bool { text.isBlank }
        return RequiredField.allCases.filter { field in
            switch field {
            case .title: isBlank(listing.title)
            case .price: listing.price <= 0
            case .rooms: !Self.roomsRange.contains(listing.roomsCount)
            case .zone: isBlank(property.zone)
            case .address: isBlank(property.exactAddress)
            case .city: isBlank(property.city)
            }
        }
    }

    var hasUnsavedChanges: Bool { formContent != originalForm }

    /// Solo lo que edita el usuario: sin ids, fechas ni coordenadas.
    private struct FormContent: Equatable {
        let texts: [String]
        let price: Double
        let rooms: Int
        let status: ListingStatusEnum
        let photos: [String]
        let lists: [[String]]
        let services: [ListingSharedService]
    }

    private var formContent: FormContent {
        FormContent(
            texts: [listing.title, listing.sizeDescription, property.zone, property.exactAddress,
                    property.address2, property.city, property.state, property.zip],
            price: listing.price,
            rooms: listing.roomsCount,
            status: listing.status,
            photos: formPhotos,
            lists: [
                ListingSuggestions.normalized(amenities.map(\.name), suggestions: ListingSuggestions.amenities),
                ListingSuggestions.normalized(rules.map(\.ruleText), suggestions: ListingSuggestions.rules),
                ListingSuggestions.normalized(places.map(\.placeDescription), suggestions: ListingSuggestions.places)
            ],
            services: cleanServices
        )
    }
}

// MARK: - Fotos del formulario
public extension ListingViewModel{

    static let maxPhotos = 5

    /// La primera es la portada.
    func addPhotos(_ urls: [String]) {
        updatePhotos { Array(($0 + urls).prefix(Self.maxPhotos)) }
    }

    func removePhoto(_ url: String) {
        updatePhotos { $0.filter { $0 != url } }
    }

    func makeCover(_ url: String) {
        updatePhotos { [url] + $0.filter { $0 != url } }
    }

    private func updatePhotos(_ transform: ([String]) -> [String]) {
        guard !isSaving else { return }
        formPhotos = transform(formPhotos)
    }

    /// Convierte las fotos elegidas en archivos listos para subir. Las que no se pueden leer se avisan.
    func pickPhotos(_ items: [PhotosPickerItem]) async {
        guard !items.isEmpty, !isSaving, !isLoadingPhotos else { return }
        isLoadingPhotos = true
        defer { isLoadingPhotos = false }

        for item in items {
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    throw ListingPhotoConverter.UnreadableImage()
                }
                addPhotos([try await ListingPhotoConverter.temporaryFile(from: data)])
            } catch {
                e("ListingViewModel -> pickPhotos", error: error)
                errorMessage = L10n.string("listing.photos.read_error")
            }
        }
    }
}

// MARK: - Modificar y eliminar
public extension ListingViewModel{

    /// Llena el formulario. Si algo falla no se muestra, para no guardar encima datos incompletos.
    func startEditing(id: String) async {
        guard !isFormReady else { return }
        loadFailed = false
        do {
            async let photos = repository.getListingPhotos(id: id)
            async let services = repository.getSharedServices(id: id)
            async let rules = repository.getRules(id: id)
            async let places = repository.getNearbyPlaces(id: id)
            async let amenities = repository.getAmenities(id: id)
            async let current = currentListing(id: id)
            let listing = try await repository.getListingRow(id: id)
            let property = try await repository.getPropertyRow(id: listing.propertyId)
            let lists = try await (photos, services, rules, places, amenities)

            isFull = await current?.isFull ?? false
            self.listing = listing
            self.property = property
            self.services = lists.1
            self.rules = lists.2.sorted { $0.displayOrder < $1.displayOrder }
            self.places = lists.3
            self.amenities = lists.4
            let photoUrls = lists.0.map(\.photoUrl)
            // Hay anuncios de ejemplo con portada pero sin filas de fotos.
            formPhotos = photoUrls.isEmpty ? [listing.coverPhotoUrl].compactMap { $0 }.filter { !$0.isEmpty } : photoUrls

            storedListing = listing
            storedProperty = property
            storedPhotos = photoUrls
            storedServices = cleanServices
            storedRules = Self.clean(self.rules.map(\.ruleText))
            storedPlaces = Self.clean(self.places.map(\.placeDescription))
            storedAmenities = Self.clean(self.amenities.map(\.name))
            originalForm = formContent
            isFormReady = true
        } catch {
            guard !Task.isCancelled else { return }
            e("ListingViewModel -> startEditing", error: error)
            loadFailed = true
        }
    }

    func deleteListing(router: NavigationRouter?) async {
        guard !isSaving, let listingId = storedListing?.id else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            try await repository.deleteListing(id: listingId)
        } catch {
            e("ListingViewModel -> deleteListing", error: error)
            errorMessage = L10n.string("listing.delete.error")
            return
        }
        NotificationCenter.default.post(name: .listingsChanged, object: nil)
        await removeUnusedFiles(listingId: listingId, keepUrls: [])
        router?.popToRoot()
    }

    /// Si falla solo quedan archivos sueltos, así que no se interrumpe lo demás.
    private func removeUnusedFiles(listingId: String, keepUrls: [String]) async {
        guard let userId = user.id else { return }
        do {
            try await photoFiles.removeUnused(userId: userId, listingId: listingId, keepUrls: keepUrls)
        } catch {
            e("ListingViewModel -> removeUnusedFiles", error: error)
        }
    }
}

// MARK: - Guardar
public extension ListingViewModel{

    /// Inserta lo que aún no existe y modifica lo que ya existe, así que se puede reintentar si falla a la mitad.
    func saveChanges(router: NavigationRouter?) async {
        guard !isSaving, !isLoadingPhotos else { return }
        isSaving = true
        errorMessage = nil
        let pickedPhotos = formPhotos

        do {
            try await save()
            isSaving = false
            router?.back()
        } catch {
            e("ListingViewModel -> saveChanges", error: error)
            errorMessage = error.localizedDescription
            // Sin anuncio nada usa los archivos ya subidos: se borran y el reintento los sube de nuevo.
            if storedListing == nil {
                formPhotos = pickedPhotos
                if let listingId = listing.id { await removeUnusedFiles(listingId: listingId, keepUrls: []) }
            }
            isSaving = false
        }
        if storedListing != nil { NotificationCenter.default.post(name: .listingsChanged, object: nil) }
    }

    private func save() async throws {
        if user.id == nil { user = try await repository.getCurrentUserData() }
        guard let userId = user.id else { throw URLError(.userAuthenticationRequired) }

        property.countryCode = "MX"
        try await updateCoordinates()

        // Los ids se conservan entre reintentos: la carpeta de Storage usa el del anuncio.
        let propertyId = property.id ?? Self.newId()
        let listingId = listing.id ?? Self.newId()
        property.id = propertyId
        listing.id = listingId
        listing.propertyId = propertyId

        try await uploadPhotos(userId: userId, listingId: listingId)
        listing.coverPhotoUrl = formPhotos.first

        if storedProperty == nil {
            property.titularUserId = userId
            property = try await repository.saveProperty(property: property, saveLocally: false)
        } else {
            property = try await repository.updateProperty(property)
        }
        storedProperty = property

        if storedListing == nil {
            listing.titularUserId = userId
            listing.currency = "MXN"
            listing = try await repository.saveListing(listing: listing, saveLocally: false)
        } else {
            listing = try await repository.updateListing(listing)
        }
        storedListing = listing
        let isTitular = await saveTitular()

        try await savePhotos(listingId: listingId)
        try await saveAmenities(listingId: listingId)
        try await saveRules(listingId: listingId)
        try await savePlaces(listingId: listingId)
        try await saveServices(listingId: listingId)
        await removeUnusedFiles(listingId: listingId, keepUrls: formPhotos)
        originalForm = formContent
        // Hasta el final para que un fallo aquí no impida guardar el contenido del anuncio.
        guard isTitular else { throw TitularError() }
    }

    /// Conserva las coordenadas guardadas mientras no cambie la dirección.
    private func updateCoordinates() async throws {
        if let stored = storedProperty, stored.latitude != nil, stored.longitude != nil,
           stored.exactAddress == property.exactAddress,
           stored.city == property.city,
           stored.state == property.state {
            property.latitude = stored.latitude
            property.longitude = stored.longitude
            return
        }
        let coordinate = try await getCoordinates()
        property.latitude = coordinate.latitude
        property.longitude = coordinate.longitude
    }

    /// Cambia cada foto local por su URL al subirla; las que ya son URL se conservan.
    private func uploadPhotos(userId: String, listingId: String) async throws {
        for (index, photo) in formPhotos.enumerated() where !photo.hasPrefix("http") {
            do {
                formPhotos[index] = try await photoFiles.upload(userId: userId, listingId: listingId, fileUrl: photo)
            } catch {
                e("ListingViewModel -> uploadPhotos", error: error)
                throw PhotoUploadError()
            }
        }
    }

    // Cada lista inserta primero las filas nuevas y luego borra las anteriores: si algo falla no se pierde nada.
    // Las filas llevan ids nuevos porque estas tablas no permiten UPDATE. `stored…` queda en nil mientras
    // se escribe, para que el reintento repita la lista aunque el usuario la deje como estaba.

    private func savePhotos(listingId: String) async throws {
        let urls = formPhotos
        guard urls != storedPhotos else { return }
        storedPhotos = nil
        let now = Date().ISO8601Format()
        let rows = urls.enumerated().map { index, url in
            ListingPhoto(id: Self.newId(), listingId: listingId, photoUrl: url,
                         displayOrder: index + 1, isCover: index == 0, createdAt: now)
        }
        if !rows.isEmpty { try await repository.saveListingPhotos(photos: rows) }
        try await repository.deleteOtherListingRows(table: "listing_photos", listingId: listingId, keepIds: rows.map(\.id))
        storedPhotos = urls
    }

    private func saveAmenities(listingId: String) async throws {
        let names = Self.clean(amenities.map(\.name))
        guard names != storedAmenities else { return }
        storedAmenities = nil
        let rows = names.map { ListingAmenity(id: Self.newId(), listingId: listingId, name: $0) }
        if !rows.isEmpty { try await repository.saveAmenities(amenities: rows) }
        try await repository.deleteOtherListingRows(table: "listing_amenities", listingId: listingId, keepIds: rows.compactMap(\.id))
        storedAmenities = names
    }

    private func saveRules(listingId: String) async throws {
        let texts = Self.clean(rules.map(\.ruleText))
        guard texts != storedRules else { return }
        storedRules = nil
        let rows = texts.enumerated().map { index, text in
            ListingRule(id: Self.newId(), listingId: listingId, ruleText: text, displayOrder: index + 1)
        }
        if !rows.isEmpty { try await repository.saveListingRules(rules: rows) }
        try await repository.deleteOtherListingRows(table: "listing_rules", listingId: listingId, keepIds: rows.compactMap(\.id))
        storedRules = texts
    }

    private func savePlaces(listingId: String) async throws {
        let texts = Self.clean(places.map(\.placeDescription))
        guard texts != storedPlaces else { return }
        storedPlaces = nil
        let rows = texts.map { ListingNearbyPlace(id: Self.newId(), listingId: listingId, placeDescription: $0) }
        if !rows.isEmpty { try await repository.saveNearbyPlaces(places: rows) }
        try await repository.deleteOtherListingRows(table: "listing_nearby_places", listingId: listingId, keepIds: rows.compactMap(\.id))
        storedPlaces = texts
    }

    private func saveServices(listingId: String) async throws {
        let items = cleanServices
        guard items != storedServices else { return }
        storedServices = nil
        let rows = items.map { $0.copy(id: Self.newId(), listingId: listingId) }
        if !rows.isEmpty { try await repository.saveSharedServices(services: rows) }
        try await repository.deleteOtherListingRows(table: "listing_shared_services", listingId: listingId, keepIds: rows.compactMap(\.id))
        storedServices = items
    }

    /// Servicios con nombre, sin ids para poder compararlos por contenido.
    private var cleanServices: [ListingSharedService] {
        services.compactMap { service in
            let name = service.name.trimmingCharacters(in: .whitespacesAndNewlines)
            return name.isEmpty ? nil : ListingSharedService(name: name, amount: service.amount)
        }
    }

    private static func clean(_ texts: [String]) -> [String] {
        texts.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    private static func newId() -> String { UUID().uuidString.lowercased() }

    /// Se repite en cada guardado para reparar a quien quedó a medias; si ya es titular no cambia nada.
    /// La ocupación va primero para que exista cuando aparezcan las tabs de titular.
    private func saveTitular() async -> Bool {
        guard let propertyId = property.id, let userId = user.id else { return false }
        do {
            try await repository.addTitularOccupant(propertyId: propertyId, userId: userId)
            guard user.role != .leaseholder else { return true }
            try await repository.markUserAsLeaseholder(userId: userId)
            user = try await authRepository.refreshSessionUser()
            // RLS puede ignorar el UPDATE sin lanzar error, por eso se revisa el rol guardado.
            if user.role != .leaseholder {
                e("ListingViewModel -> saveTitular: el rol sigue siendo \(user.role.rawValue)")
            }
            return user.role == .leaseholder
        } catch {
            e("ListingViewModel -> saveTitular", error: error)
            return false
        }
    }
}

private struct TitularError: LocalizedError {
    var errorDescription: String? { L10n.string("listing.publish.titular_error") }
}

private struct PhotoUploadError: LocalizedError {
    var errorDescription: String? { L10n.string("listing.photos.upload_error") }
}

extension Foundation.Notification.Name {
    /// Se creó, modificó o eliminó un anuncio: quien los muestre debe recargarlos.
    static let listingsChanged = Foundation.Notification.Name("listingsChanged")
}
