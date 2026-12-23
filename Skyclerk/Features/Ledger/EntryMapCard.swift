//
// EntryMapCard.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import MapKit
import SwiftUI

/// Shows where an entry was made.
struct EntryMapCard: View {
    var place: Coordinate

    private static let height: CGFloat = 200
    private static let width: CGFloat = 338

    var body: some View {
        Map(initialPosition: .region(Self.region(around: place)), interactionModes: [.pan, .zoom]) {
            Marker("", coordinate: Self.center(place)).tint(Color(hex: 0xEA4335))
        }
        .frame(height: Self.height)
        .entryCard()
        .accessibilityIdentifier("entry-map")
    }

    /// The area Google's zoom level 14 covers at the card's size. Its scale depends on the latitude.
    static func region(around place: Coordinate) -> MKCoordinateRegion {
        let metersPerPoint = 156_543.03 * cos(place.latitude * .pi / 180) / pow(2, 14)
        return MKCoordinateRegion(center: center(place), latitudinalMeters: metersPerPoint * height,
                                  longitudinalMeters: metersPerPoint * width)
    }

    /// The place in MapKit's own type.
    private static func center(_ place: Coordinate) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
    }
}
