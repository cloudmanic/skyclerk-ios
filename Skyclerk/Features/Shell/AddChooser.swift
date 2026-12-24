//
// AddChooser.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// What the Add key opens: three big keys low on the screen.
struct AddChooser: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Add").type(Typography.title).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                Text("What happened?").type(Typography.small).fontWeight(.semibold).foregroundStyle(Theme.mute)
            }
            .textInset()
            .padding(.bottom, 6)
            Button { app.addEntry(.income) } label: { Label("Add income", systemImage: "plus") }
                .buttonStyle(.key(.plain, size: .big))
                .accessibilityIdentifier("add-income")
            Button { app.addEntry(.expense) } label: { Label("Add expense", systemImage: "minus") }
                .buttonStyle(.key(.plain, size: .big))
                .accessibilityIdentifier("add-expense")
            Button { app.snapReceipt() } label: { Label("Snap a receipt", systemImage: "camera") }
                .buttonStyle(.key(.sun, size: .big))
                .accessibilityIdentifier("snap-receipt")
            LeaveKey(isAlone: true).padding(.top, 4)
        }
        .padding(.horizontal, Metrics.gutter)
        .padding(.top, 22)
        .padding(.bottom, 12)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("add-chooser")
    }
}
