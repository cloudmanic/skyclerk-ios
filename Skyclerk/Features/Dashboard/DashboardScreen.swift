//
// DashboardScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The first place: how the year is going. A placeholder until the screen is built.
struct DashboardScreen: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        Screen("Dashboard", trailing: app.activeAccount?.name) {
            PlaceholderNote()
            GroupCard {
                NavRow("Reports", icon: "chart.bar") { app.router.push(.reports) }
                NavRow("Income Statement", icon: "list.bullet") { app.router.push(.incomeStatement) }
                NavRow("Activity", icon: "clock") { app.router.push(.activity) }
            }
        }
    }
}
