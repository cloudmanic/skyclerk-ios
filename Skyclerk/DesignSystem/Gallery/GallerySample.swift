//
// GallerySample.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import SwiftUI

/// One month of a made-up business, put together from the components with fixed values, to judge the look as a whole.
struct GallerySample: View {
    /// The stretches of time the hero offers.
    private enum Span: String, CaseIterable {
        case month, quarter, year
    }

    @State private var span = Span.month

    private static let months: [MonthBars.Month] = zip(["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"],
                                                       [-410, -180, 60, -70, 150, 210, -40, 240, 300, 320, 500, 1157.37])
        .map { MonthBars.Month($0, $1) }

    var body: some View {
        Screen("Sample", trailing: "Wed, Dec 23", width: .wide, hidesHeadline: true, placement: .side) {
            hero
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel("December was the big one.")
                MonthBars(Self.months, note: "best month yet")
            }
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel("Where it went")
                CategoryBars([.init("Contract Labor", 1200), .init("Travel Costs", 412.60), .init("Office Supplies", 63.18)])
            }
            entries
        }
    }

    /// The sentence the page opens with.
    private var hero: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("You made").type(Typography.display).foregroundStyle(Theme.heroInk)
            Figure("$1,157.37").padding(.vertical, 2)
            Text("this month.").type(Typography.display).foregroundStyle(Theme.heroInk)
            WordTabs(selection: $span, segments: Span.allCases.map { Segment($0, $0.rawValue.capitalized) }, style: .loop).padding(.top, 16)
            TotalsStrip([.init("came in", 3338.95, flow: .incoming), .init("went out", 2181.58, flow: .outgoing)]).padding(.top, 14)
        }
        .padding(.top, 8)
    }

    /// The latest lines of the ledger, one of them still being read.
    private var entries: some View {
        RowGroup("December", detail: "2026") {
            Tag("3 new")
        } content: {
            LedgerRow(name: "Acme Design", amount: 123.45, date: Self.day(23), meta: "Consulting")
            LedgerRow(name: "Northwind Traders", amount: 420, date: Self.day(22), meta: "Sales", labels: ["Client A"])
            LedgerRow(name: "Bluebird Coffee", amount: -14.75, date: Self.day(21), meta: "Meals", labels: ["Client A", "Tax Deductible"])
            LedgerRow(name: "Cascade Hosting", amount: -79, date: Self.day(20), meta: "Software", labels: ["Tax Deductible"], attachments: 1)
            ListRow("Being read right now", subtitle: "Snapped today") { ReceiptThumb(.reading) } trailing: { PenWord("Pending", .blue) }
        }
    }

    /// A day of December 2026, so the rows read the same whenever the page is opened.
    static func day(_ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 12)) ?? Date()
    }
}
#endif
