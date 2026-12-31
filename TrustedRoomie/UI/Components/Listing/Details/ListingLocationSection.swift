//
//  ListingLocationSection.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI
import MapKit
import Combine

public struct ListingLocationSection: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @ObservedObject private var vm = ListingViewModel()
    public var  listing: ListingWithProperty

    public init(
        vm :ListingViewModel,
        listing: ListingWithProperty
    ) {
        self.vm = vm
        self.listing = listing
    }

    public var body: some View {
        FlatSection(title: L10n.string(vm.showsExactAddress == true ? "common.address" : "listing.detail.location")) {
            // Sin coordenadas el mapa mostraría el punto 0,0, en el mar.
            if let latitude = listing.latitude, let longitude = listing.longitude {
                let place = listing.getMapPlace()
                let position = MapCameraPosition.region(MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                ))
                Map(initialPosition: position, interactionModes: []) {
                    Marker(place.title, coordinate: place.coordinate).tag(place.id)
                }
                .mapStyle(.standard(elevation: .flat))
                .frame(maxWidth: .infinity)
                .frame(height: 112)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            }

            if let showsExactAddress = vm.showsExactAddress {
                LocationInfoMessage(
                    visibleZone: listing.zone.orEmpty,
                    exactAddress: showsExactAddress ? listing.exactAddress : nil
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}


public struct LocationInfoMessage: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var visibleZone: String
    public var fullMessage: String
    private let highlightedPrefix: String
    private let hasExactAddress: Bool

    /// Con `exactAddress` muestra la dirección; sin ella, solo la zona y el aviso de privacidad.
    public init(visibleZone: String, exactAddress: String? = nil) {
        self.visibleZone = visibleZone
        self.hasExactAddress = !exactAddress.isBlank
        if exactAddress.isBlank {
            self.highlightedPrefix = L10n.Listing.visibleZone(visibleZone)
            self.fullMessage = L10n.Listing.visibleZoneNotice(highlightedPrefix)
        } else {
            self.highlightedPrefix = L10n.Listing.exactAddress(exactAddress.orEmpty)
            self.fullMessage = highlightedPrefix
        }
    }

    private var highlightedText: AttributedString {
        fullMessage.highlight(words: [highlightedPrefix], color: Color.roomie.ink)
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(hasExactAddress ? "outline_location_on_24" : "outline_lock_24")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
                .foregroundStyle(Color.roomie.ink)

            BasicText(highlightedText)
                .roomieFont(.captionStrong)
                .foregroundStyle(Color.roomie.mute)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Color.roomie.sand.opacity(0.75))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}


