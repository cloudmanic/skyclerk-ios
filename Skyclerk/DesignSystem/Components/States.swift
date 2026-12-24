//
// States.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// What a list shows when there is nothing in it: a dashed box, a few words and an optional key.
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
        VStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 26, weight: .bold)).foregroundStyle(Theme.ink).accessibilityHidden(true)
            Text(title).type(Typography.name).foregroundStyle(Theme.ink)
            if let message {
                Text(message).type(Typography.small).foregroundStyle(Theme.mute)
            }
            if let actionTitle {
                Button(actionTitle, action: action).buttonStyle(.key(.sun)).padding(.top, 8)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 20)
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity)
        .overlay {
            RoundedRectangle(cornerRadius: Metrics.Radius.group)
                .strokeBorder(Theme.dashed, style: StrokeStyle(lineWidth: Metrics.Border.card, dash: [6, 5]))
        }
    }
}

/// What a screen shows while its first data loads.
struct LoadingState: View {
    var text: String

    /// Creates a loading state.
    init(_ text: String = "Loading…") { self.text = text }

    var body: some View {
        VStack(spacing: 12) {
            KeySpinner()
            Text(text).type(Typography.small).foregroundStyle(Theme.mute)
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
        NoteCard {
            VStack(alignment: .leading, spacing: 10) {
                Stamp("Did not load", .red)
                Text(message).type(Typography.body).foregroundStyle(Theme.ink)
                Button { retry() } label: { Label("Try again", systemImage: "arrow.clockwise") }
                    .buttonStyle(.key(.plain))
            }
        }
    }
}

/// The key under a list that fetches the next page.
struct LoadMoreKey: View {
    var isLoading: Bool
    var action: () -> Void

    /// Creates the key. While loading it shows the spinner and ignores taps.
    init(isLoading: Bool = false, action: @escaping () -> Void) {
        self.isLoading = isLoading
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            if isLoading { KeySpinner(size: 7) } else { Text("Load more") }
        }
        .buttonStyle(.key(.plain, fills: true))
        .disabled(isLoading)
        .accessibilityIdentifier("load-more")
    }
}

/// Three small keys pressed one after the other. Stands still when Reduce Motion is on.
struct KeySpinner: View {
    var size: CGFloat = 10

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let beat = reduceMotion ? 0 : Int(timeline.date.timeIntervalSinceReferenceDate / 0.22) % 3
            HStack(spacing: size * 0.6) {
                ForEach(0..<3, id: \.self) { index in
                    let isDown = !reduceMotion && index == beat
                    RoundedRectangle(cornerRadius: size * 0.3)
                        .fill(Theme.sun)
                        .overlay { RoundedRectangle(cornerRadius: size * 0.3).strokeBorder(Theme.keyLine, lineWidth: 1.5) }
                        .frame(width: size, height: size)
                        .offset(y: isDown ? 2 : 0)
                        .background { RoundedRectangle(cornerRadius: size * 0.3).fill(Theme.keyLine).offset(y: 2) }
                }
            }
            .padding(.bottom, 2)
        }
        .accessibilityLabel("Loading")
    }
}
