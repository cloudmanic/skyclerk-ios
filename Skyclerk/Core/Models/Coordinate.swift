//
// Coordinate.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A place on the map, free of CoreLocation so models stay simple values.
struct Coordinate: Sendable, Equatable {
    var latitude: Double
    var longitude: Double
}
