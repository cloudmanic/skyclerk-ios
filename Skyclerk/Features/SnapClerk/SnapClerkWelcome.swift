//
// SnapClerkWelcome.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// What Snap!Clerk does, for an account that has not sent a receipt yet.
struct SnapClerkWelcome: View {
    @Environment(\.layoutClass) private var layout

    var body: some View {
        Group {
            // Only a wide window has the whole page to itself. On a medium one the hero already takes a column.
            if layout.usesSidebar {
                Columns { promise; steps }
            } else {
                VStack(alignment: .leading, spacing: Metrics.sectionGap) { promise; steps }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("snapclerk-welcome")
    }

    /// The picture and what it means.
    private var promise: some View {
        VStack(alignment: .leading, spacing: 18) {
            picture
            VStack(alignment: .leading, spacing: 6) {
                Text("Receipts in, bookkeeping done.").type(Typography.headline).foregroundStyle(Theme.ink)
                Text("Skip the typing. You snap, we file.").type(Typography.body).foregroundStyle(Theme.ink2)
            }
        }
    }

    /// The three steps from paper to ledger.
    private var steps: some View {
        RowGroup {
            step(1, "Snap the receipt", "A photo or a PDF. Crumpled is fine.")
            step(2, "We read it", "Who, when, how much and what for.")
            step(3, "It lands in your ledger", "With the receipt attached, ready for tax time.")
        }
    }

    /// One step with its number.
    private func step(_ number: Int, _ title: String, _ detail: String) -> some View {
        ListRow(title, subtitle: detail) {
            Text("\(number)").type(Typography.day).foregroundStyle(Theme.ink).frame(minWidth: 28, alignment: .leading)
        }
    }

    /// A paper receipt turning into a ledger entry.
    private var picture: some View {
        HStack(spacing: 10) {
            DrawnReceipt()
            PenArrow(from: UnitPoint(x: 0.05, y: 0.75), bend: UnitPoint(x: 0.45, y: 0.1), to: UnitPoint(x: 0.92, y: 0.6))
                .frame(width: 46, height: 34)
            VStack(alignment: .leading, spacing: 7) {
                Avatar(name: "Bluebird Coffee")
                Text("Bluebird Coffee").type(Typography.name).foregroundStyle(Theme.ink)
                Text("Meals").type(Typography.meta).foregroundStyle(Theme.ink2)
                MoneyText(Decimal(string: "-14.75") ?? 0)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityHidden(true)
    }
}

/// A paper receipt, big enough to be a picture of its own.
struct DrawnReceipt: View {
    var scale: CGFloat = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 5 * scale) {
            Text("BLUEBIRD").frame(maxWidth: .infinity)
            line("Latte", "4.50")
            line("Scone", "3.75")
            line("Sandwich", "6.50")
            Theme.ink2.frame(height: Metrics.Border.rule)
            line("Total", "14.75").fontWeight(.heavy).marked(outset: 4)
        }
        .type(Typography.money.sized(9.5 * scale))
        .foregroundStyle(Theme.onSun)
        .padding(.horizontal, 10 * scale)
        .padding(.top, 12 * scale)
        .padding(.bottom, 18 * scale)
        .frame(width: 112 * scale)
        .background(Theme.sheet, in: TornPaper())
        .overlay { TornPaper().stroke(Theme.ink2, lineWidth: Metrics.Border.rule) }
        .environment(\.colorScheme, .light)
        .accessibilityHidden(true)
    }

    /// One thing bought and its price.
    private func line(_ name: String, _ price: String) -> some View {
        HStack(spacing: 2) {
            Text(name)
            Spacer(minLength: 0)
            Text(price)
        }
        .lineLimit(1)
    }
}

/// A sheet of paper torn off at the bottom.
struct TornPaper: Shape {
    var toothDepth: CGFloat = 5

    /// Draws straight sides and a zigzag bottom edge with teeth of about nine points.
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY - toothDepth))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - toothDepth))
        let teeth = max(3, Int(rect.width / 9))
        let step = rect.width / CGFloat(teeth)
        for tooth in 0..<teeth {
            let right = rect.maxX - CGFloat(tooth) * step
            path.addLine(to: CGPoint(x: right - step / 2, y: rect.maxY))
            path.addLine(to: CGPoint(x: right - step, y: rect.maxY - toothDepth))
        }
        path.closeSubpath()
        return path
    }
}
