//
// SnapCounter.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Snap!Clerk usage as a mechanical counter with a meter, on a dark card.
struct SnapCounter: View {
    var used: Int
    /// The plan's limit for the period, or nil when there is none.
    var limit: Int?
    /// The period in words, e.g. "December".
    var period: String

    /// Creates the counter.
    init(used: Int, limit: Int?, period: String) {
        self.used = used
        self.limit = limit
        self.period = period
    }

    var body: some View {
        HStack(spacing: 14) {
            HStack(spacing: 3) {
                ForEach(Array(Self.digits(used).enumerated()), id: \.offset) { _, digit in
                    Text(String(digit))
                        .type(Typography.counter)
                        .foregroundStyle(Theme.sun)
                        .frame(minWidth: 26, minHeight: 36)
                        .background(Theme.well, in: RoundedRectangle(cornerRadius: 6))
                }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 7) {
                summary.type(Typography.small).foregroundStyle(.white)
                if let limit {
                    GeometryReader { bar in
                        let share = limit > 0 ? min(1, CGFloat(used) / CGFloat(limit)) : 0
                        Capsule().fill(Theme.track)
                        Capsule().fill(Theme.sun).frame(width: max(8, bar.size.width * share))
                    }
                    .frame(height: 8)
                    .accessibilityHidden(true)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.colorScheme, .dark)
        .inkBox(Theme.till, radius: Metrics.Radius.group, line: Theme.tillEdge)
        .accessibilityElement(children: .combine)
    }

    /// "3 of 100 snaps used in December", the count in bold.
    private var summary: Text {
        let count = limit.map { "\(used) of \($0) snaps used" } ?? "\(used) \(used == 1 ? "snap" : "snaps")"
        return Text("\(Text(count).fontWeight(.heavy)) in \(period)")
    }

    /// At least three digits, so the counter looks like one.
    static func digits(_ value: Int) -> [Character] {
        let text = String(max(0, value))
        return Array(String(repeating: "0", count: max(0, 3 - text.count)) + text)
    }
}
