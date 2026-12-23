//
// TableHeaders.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The Date / Vendor / Amount row above a ledger list.
struct LedgerColumnHeader: View {
    /// One point less on the Search tab.
    var height: CGFloat = 43
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            GeometryReader { row in
                HStack(spacing: 0) {
                    Text("Date").padding(.leading, 12).frame(width: row.size.width * 3 / 12, alignment: .leading)
                    Text("Vendor").padding(.leading, 12).frame(width: row.size.width * 4 / 12, alignment: .leading)
                    Text("Amount").padding(.trailing, 12).frame(maxWidth: .infinity, alignment: .trailing)
                }
                .frame(maxHeight: .infinity)
                .offset(y: height == 43 ? -1 / 3 : 0)
            }
            .ionicFont(14, .semibold)
            .foregroundStyle(.black)
            .lightTextShadow()
            .frame(height: height)
            .background(Palette.tableHeader)
            .overlay(alignment: .bottom) { Palette.rowBorder.frame(height: 1) }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("column-header")
    }
}

/// The thin row with the account's name above a list.
struct AccountNameHeader: View {
    var name: String
    /// Nil on the Snap!Clerk tab, where a tap does nothing.
    var action: (() -> Void)?

    var body: some View {
        Button { action?() } label: {
            Text(name)
                .ionicFont(13, .semibold)
                .foregroundStyle(Palette.accountBarText)
                .lightTextShadow()
                .lineLimit(1)
                .padding(.leading, 16 + 2 / 3)
                .padding(.trailing, 8)
                .frame(maxWidth: .infinity)
                .padding(.top, 2 / 3)
                // On the Snap!Clerk tab the hybrid tucks the first point under the segments.
                .offset(y: action == nil ? -1 : 0)
                .frame(height: 30)
                .background(Palette.accountBar)
                .overlay(alignment: .bottom) { if action == nil { Palette.rowBorder.frame(height: 1) } }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("account-header")
    }
}
