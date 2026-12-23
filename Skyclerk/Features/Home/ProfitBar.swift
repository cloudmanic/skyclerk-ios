//
// ProfitBar.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The year's profit and loss at the bottom of the Ledger tab. Filters and searches do not change it.
struct ProfitBar: View {
    var total: ProfitAndLoss

    var body: some View {
        HStack(spacing: 0) {
            Text("\(String(total.year)) Profit & Loss".uppercased())
                .foregroundStyle(Palette.profitLabel)
            Spacer(minLength: 12)
            Text(Money.profitAndLoss(total.value))
                .foregroundStyle(.white)
                .accessibilityIdentifier("profit-total")
        }
        .ionicFont(16, .semibold)
        .darkTextShadow()
        .lineLimit(1)
        .padding(.horizontal, 12)
        .padding(.bottom, 2 / 3)
        .frame(height: 43)
        // The hybrid tucks the last two points of the bar under the footer.
        .background(alignment: .top) { Rectangle().fill(ButtonGradient.profitBar).frame(height: 44) }
        .clipped()
        .padding(.top, 1)
        .background(alignment: .top) { Palette.rowBorder.frame(height: 1) }
    }
}
