//
// AddChooser.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// What the Add dot opens: the three ways to add, low on the screen.
struct AddChooser: View {
    @Environment(AppModel.self) private var app
    @Environment(\.leaveScreen) private var leave

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What happened?").type(Typography.titleSmall).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                .padding(.bottom, 6)
            Button { app.addEntry(.income) } label: { Label("Add income", systemImage: "plus") }
                .buttonStyle(.pill(.plain, size: .big))
                .accessibilityIdentifier("add-income")
            Button { app.addEntry(.expense) } label: { Label("Add expense", systemImage: "minus") }
                .buttonStyle(.pill(.plain, size: .big))
                .accessibilityIdentifier("add-expense")
            Button { app.snapReceipt() } label: { Label("Snap a receipt", systemImage: "camera.fill") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("snap-receipt")
            Button("Cancel") { leave() }
                .buttonStyle(.link)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("close")
        }
        .padding(.horizontal, Metrics.gutter)
        .padding(.top, 26)
        .padding(.bottom, 8)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("add-chooser")
    }
}
