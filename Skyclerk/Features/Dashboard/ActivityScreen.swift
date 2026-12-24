//
// ActivityScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Who changed what in this account: the whole log, a card per day, a page at a time.
struct ActivityScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var model = ActivityModel()

    var body: some View {
        Screen("Activity", trailing: layout == .compact ? nil : model.rangeText) {
            if model.hasLoaded, !app.isSwitchingAccount {
                if model.items.isEmpty {
                    EmptyState(icon: "clock", title: "Nothing has happened yet",
                               message: "Every entry added, changed or deleted and every receipt sent in is written down here.",
                               actionTitle: "Add an entry") { app.openAddChooser() }
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("activity-empty")
                } else {
                    ForEach(ActivityDay.days(model.items)) { day in
                        RowGroup(day.title(), detail: day.detail(), tone: day.isToday() ? .current : .past) {
                            ForEach(day.items) { ActivityRow(activity: $0) }
                        }
                    }
                    footer
                }
            } else if let message = model.errorMessage {
                ErrorState(message) { Task { await model.reload(from: app) } }
            } else {
                LoadingState("Reading the log…")
            }
        }
        // Unstructured, so a redraw during the pull cannot cancel the load half way.
        .refreshable { await Task { await model.reload(from: app) }.value }
        .task(id: app.booksVersion) { await model.reload(from: app) }
    }

    /// How far down the log the screen is, and the key for the next page.
    @ViewBuilder private var footer: some View {
        if let text = model.rangeText {
            Text(text)
                .type(Typography.small)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.ink2)
                .frame(maxWidth: .infinity)
                .padding(.top, 2)
                .accessibilityIdentifier("activity-range")
        }
        if model.canLoadMore {
            LoadMoreButton(isLoading: model.isLoadingMore) { Task { await model.loadMore(from: app) } }
        }
    }
}
