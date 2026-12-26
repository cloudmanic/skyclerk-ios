//
// SnapCounter.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Snap!Clerk usage as a tally: pen strokes, how many snaps are used, and a note with how many are left.
struct SnapCounter: View {
    var used: Int
    /// The plan's limit for the period, or nil when there is none.
    var limit: Int?
    /// The period in words, e.g. "this month".
    var period: String

    @Environment(\.surface) private var surface

    /// Creates the counter.
    init(used: Int, limit: Int?, period: String) {
        self.used = used
        self.limit = limit
        self.period = period
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            PenSign(.tally, size: 30)
            summary.type(Typography.slip.sized(17)).foregroundStyle(surface.ink).lineLimit(2).minimumScaleFactor(0.8)
            if let limit, limit > used {
                HandNote("\(limit - used) to go", turn: -5).lineLimit(1).fixedSize().padding(.leading, 4)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    /// "3 of 100 used this month.", the count in the heavy weight.
    private var summary: Text {
        let count = limit.map { "\(used) of \($0)" } ?? "\(used) \(used == 1 ? "snap" : "snaps")"
        return Text("\(Text(count).font(Typography.field.weighted(800).font(.large))) used \(period).")
    }
}
