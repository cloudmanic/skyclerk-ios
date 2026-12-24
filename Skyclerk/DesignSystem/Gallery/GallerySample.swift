//
// GallerySample.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import SwiftUI

/// The Dashboard board rebuilt from the components with fixed values, to judge the look as a whole.
struct GallerySample: View {
    @Environment(\.layoutClass) private var layout

    private static let months: [MonthBars.Month] = zip(["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"],
                                                       [-410, -180, 60, -70, 150, 210, -40, 240, 300, 320, 500, 1157.37])
        .map { MonthBars.Month($0, $1) }

    var body: some View {
        Screen("Juniper Studio", trailing: "Wed, Dec 23", width: .wide, smallTitle: true) {
            if layout == .compact {
                sign.frame(maxWidth: .infinity)
                greeting
                till
                went
                recent
            } else {
                Columns {
                    VStack(spacing: 14) {
                        sign.frame(maxWidth: .infinity)
                        greeting
                        went
                    }
                    VStack(spacing: 14) {
                        till
                        recent
                    }
                }
            }
        }
    }

    private var sign: some View {
        HangingSign(top: "2026 profit & loss", big: "$2,176", bottom: "In $12,851 · Out $10,675")
            .padding(.top, -10)
    }

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Good evening, Jane.").type(Typography.headline).foregroundStyle(Theme.ink)
            Text("3 entries and 1 receipt came in this week.").type(Typography.body).foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textInset()
        .padding(.top, 8)
    }

    private var till: some View {
        TillCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    SectionLabel("2026 so far")
                    Spacer()
                    Button {} label: { Label("Reports", systemImage: "arrow.right") }.buttonStyle(.link).frame(height: 22)
                }
                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    MoneyText(2176.12, sign: .negative, tone: .inherit, style: Typography.moneyBig).foregroundStyle(Theme.sun)
                        .minimumScaleFactor(0.6)
                    Text("profit").type(Typography.smallStrong.sized(14))
                    Spacer(minLength: 4)
                    VStack(alignment: .trailing, spacing: 1) {
                        flow("In", 12851.60)
                        flow("Out", 10675.48)
                    }
                }
                MonthBars(Self.months)
                    .padding(.top, 10)
                    .overlay(alignment: .topTrailing) {
                        VStack(alignment: .trailing, spacing: 1) {
                            Text("\(Text("Dec").foregroundStyle(Theme.sun).fontWeight(.heavy)) \(Text(MoneyText.text(1157.37)).font(Typography.moneySmall.sized(11.5).font(.large)))")
                            Text("best month yet")
                        }
                        .type(Typography.meta.sized(11.5))
                        .fontWeight(.semibold)
                        .padding(.trailing, 30)
                        .padding(.top, 4)
                    }
            }
        }
    }

    /// One of the two small figures beside the big one.
    private func flow(_ label: String, _ amount: Decimal) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label).type(Typography.labelSmall).foregroundStyle(Theme.sky)
            MoneyText(amount, sign: .none, tone: .inherit, style: Typography.moneySmall.sized(12.5))
        }
    }

    private var went: some View {
        PaperCard {
            VStack(alignment: .leading, spacing: 6) {
                SectionLabel("Where it went")
                CategoryBars([.init("Contract Labor", 4800), .init("Rent", 2400), .init("Software", 1243.70)])
            }
        }
    }

    private var recent: some View {
        GroupCard("December", detail: "2026", tone: .current) {
            Tag("3 new")
        } content: {
            LedgerRow(name: "Acme Design", amount: 123.45, meta: "Wed 23 · Consulting")
            LedgerRow(name: "Acme Design", amount: 420, meta: "Tue 22 · Sales", labels: ["Client A"])
            LedgerRow(name: "Bluebird Coffee", amount: -14.75, meta: "Mon 21 · Meals", labels: ["Client A", "Tax Deductible"])
            LedgerRow(name: "Cascade Hosting", amount: -79, meta: "Sun 20 · Software", labels: ["Tax Deductible"], attachments: 1)
            ListRow("Being read right now", subtitle: "Snapped today") {
                ReceiptThumb(.reading)
            } trailing: {
                Stamp("Pending", .blue)
            }
        }
    }
}
#endif
