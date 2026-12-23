//
// SnapClerkTabView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The list of receipts sent to Snap!Clerk. Placeholder.
struct SnapClerkTabView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            AccountNameHeader(name: app.activeAccount?.name ?? "")
            Button("GET STARTED NOW!") { app.router.push(.uploadReceipt) }
                .buttonStyle(GradientButtonStyle(gradient: .yellow, height: 44.8, weight: .semibold, ink: Palette.yellowInk,
                                                 border: Palette.yellowInk, glows: false, fillsWidth: false))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.white)
        }
    }
}
