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


        let initialPosition = MapCameraPosition.region(
            MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: self.listing.latitude.orZero, longitude: self.listing.longitude.orZero),
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ))
       
        let place = self.listing.getMapPlace()

        VStack(alignment: .leading, spacing: 8) {
            Text(listing.name.orEmpty.uppercased())
                .font(.dmSans(.extraBold, size: 13))
                .lineSpacing(19.5 - 13)
                .kerning(0.65)
                .foregroundStyle(Color.roomie.mute)

            ZStack {

                Map(initialPosition: initialPosition, interactionModes: []) {
                  Marker(place.title, coordinate: place.coordinate).tag(place.id)
                }
                .mapStyle(.standard(elevation: .flat))
                .frame(maxWidth: .infinity)
                .frame(height: 112)
           
                 
            }
            .frame(maxWidth: .infinity)
            .frame(height: 112)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))

            LocationInfoMessage(visibleZone: listing.zone.orEmpty)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}


public struct LocationInfoMessage: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var visibleZone: String
    public var fullMessage: String

    public init(
        visibleZone: String = "Roma Norte, CDMX",
        fullMessage: String? = nil
    ) {
        self.visibleZone = visibleZone
        self.fullMessage = fullMessage ?? "Zona visible: \(visibleZone). La dirección exacta se comparte únicamente al concretar una visita o entrevista con el titular."
    }

    private var highlightedText: AttributedString {
        let prefix = "Zona visible: \(visibleZone)"
        return fullMessage.highlight(words: [prefix], color: Color.roomie.ink)
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image("outline_lock_24")
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)

            BasicText(highlightedText)
                .font(.dmSans(.semiBold, size: 12))
                .lineSpacing(16 - 12)
                .foregroundStyle(Color.roomie.mute)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Color.roomie.sand.opacity(0.75))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}


