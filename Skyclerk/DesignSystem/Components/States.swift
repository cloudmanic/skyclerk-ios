//
// States.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// What a list shows when there is nothing in it: a few words and an optional button.
struct EmptyState: View {
    var icon: String
    var title: String
    var message: String?
    var actionTitle: String?
    var action: () -> Void

    /// Creates an empty state. Give an action title to offer the obvious next step.
    init(icon: String = "tray", title: String, message: String? = nil, actionTitle: String? = nil, action: @escaping () -> Void = {}) {
        self.icon = icon
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).font(.system(size: 22, weight: .semibold)).foregroundStyle(Theme.ink2).accessibilityHidden(true)
                .padding(.bottom, 2)
            Text(title).type(Typography.headline).foregroundStyle(Theme.ink)
            if let message {
                Text(message).type(Typography.body).foregroundStyle(Theme.ink2)
            }
            if let actionTitle {
                Button(actionTitle, action: action).buttonStyle(.pill(.main)).padding(.top, 10)
            }
        }
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What a screen shows while its first data loads.
struct LoadingState: View {
    var text: String

    /// Creates a loading state.
    init(_ text: String = "Loading…") { self.text = text }

    var body: some View {
        VStack(spacing: 12) {
            ButtonSpinner()
            Text(text).type(Typography.label).foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .accessibilityElement(children: .combine)
    }
}

/// What a screen shows when its data could not be loaded, with a way to try again.
struct ErrorState: View {
    var message: String
    var retry: () -> Void

    /// Creates an error state. Pass `error.userMessage`.
    init(_ message: String, retry: @escaping () -> Void) {
        self.message = message
        self.retry = retry
    }

    var body: some View {
        Slip {
            VStack(alignment: .leading, spacing: 10) {
                PenWord("Did not load", .red)
                Text(message).type(Typography.body).foregroundStyle(Theme.ink)
                Button { retry() } label: { Label("Try again", systemImage: "arrow.clockwise") }
                    .buttonStyle(.pill(.plain))
            }
        }
    }
}

/// The button under a list that fetches the next page.
struct LoadMoreButton: View {
    var isLoading: Bool
    var action: () -> Void

    /// Creates the button. While loading it shows the spinner and ignores taps.
    init(isLoading: Bool = false, action: @escaping () -> Void) {
        self.isLoading = isLoading
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            if isLoading { ButtonSpinner(size: 7) } else { Text("Load more") }
        }
        .buttonStyle(.pill(.plain, fills: true))
        .disabled(isLoading)
        .accessibilityIdentifier("load-more")
    }
}

/// Three dots that light up one after the other. Stands still when Reduce Motion is on.
struct ButtonSpinner: View {
    var size: CGFloat = 10

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surface) private var surface

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let beat = reduceMotion ? 0 : Int(timeline.date.timeIntervalSinceReferenceDate / 0.22) % 3
            HStack(spacing: size * 0.6) {
                ForEach(0..<3, id: \.self) { index in
                    let isLit = !reduceMotion && index == beat
                    Blob()
                        .fill(isLit ? Theme.sun : surface.ink2.opacity(0.45))
                        .frame(width: size, height: size)
                        .scaleEffect(isLit ? 1.25 : 1)
                }
            }
        }
        .accessibilityLabel("Loading")
    }
}
