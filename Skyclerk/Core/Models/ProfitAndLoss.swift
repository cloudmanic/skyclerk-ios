//
// ProfitAndLoss.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// This year's total. A year of 0 means nothing has loaded, and the bar stays hidden.
struct ProfitAndLoss: Decodable, Sendable, Equatable {
    var year: Int
    var value: Decimal

    static let empty = ProfitAndLoss(year: 0, value: 0)
}
