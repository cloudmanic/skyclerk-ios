//
// MoreParts.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Observation
import SwiftUI

extension AppModel {
    /// Whether the signed-in user owns the active account. Only the owner may change the account and its billing.
    var isAccountOwner: Bool {
        guard let user, let activeAccount else { return false }
        return activeAccount.ownerID == user.id
    }

    /// Runs a change and explains a failure in a dialog. Returns whether it worked.
    func succeeds(_ change: () async throws -> Void) async -> Bool {
        do {
            try await change()
            return true
        } catch {
            Haptics.warning()
            await overlays.message("Oops!", error.userMessage)
            return false
        }
    }
}

extension User {
    /// "First Last", or the email address of someone without a name.
    var listName: String {
        let name = [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
        return name.isEmpty ? email : name
    }
}

/// Something a screen loads for the active account, with its loading and error states.
@MainActor
@Observable
final class AccountLoader<Value> {
    private(set) var value: Value?
    /// Why there is nothing to show, or nil.
    private(set) var errorMessage: String?
    @ObservationIgnored private var accountID: Int?

    /// Loads the value. A value on screen stays while it is loaded again and when that fails, unless it belongs to
    /// another account: the sidebar can switch accounts under any screen.
    func load(_ app: AppModel, _ fetch: () async throws -> Value) async {
        let current = app.session.accountID
        if accountID != current { value = nil }
        accountID = current
        errorMessage = nil
        do {
            let loaded = try await fetch()
            guard accountID == current, app.session.accountID == current, !Task.isCancelled else { return }
            value = loaded
        } catch {
            guard accountID == current, app.session.accountID == current, !Task.isCancelled else { return }
            if value == nil { errorMessage = error.userMessage }
        }
    }
}

/// Shows a loader's value, or that it is loading, or why it could not.
struct LoadedContent<Value, Content: View>: View {
    var loader: AccountLoader<Value>
    var loadingText: String
    var retry: () async -> Void
    @ViewBuilder var content: (Value) -> Content

    /// Creates the content.
    init(_ loader: AccountLoader<Value>, loading: String, retry: @escaping () async -> Void, @ViewBuilder content: @escaping (Value) -> Content) {
        self.loader = loader
        loadingText = loading
        self.retry = retry
        self.content = content
    }

    var body: some View {
        if let value = loader.value {
            content(value)
        } else if let message = loader.errorMessage {
            ErrorState(message) { Task { await retry() } }
        } else {
            LoadingState(loadingText)
        }
    }
}

/// The main key of a form. It shows the spinner and ignores taps while its work runs.
struct SubmitKey: View {
    var title: String
    var variant: KeyButtonStyle.Variant
    var action: () async -> Void

    @State private var isBusy = false

    /// Creates the key.
    init(_ title: String, variant: KeyButtonStyle.Variant = .sun, action: @escaping () async -> Void) {
        self.title = title
        self.variant = variant
        self.action = action
    }

    var body: some View {
        Button {
            guard !isBusy else { return }
            isBusy = true
            Task {
                await action()
                isBusy = false
            }
        } label: {
            if isBusy { KeySpinner(size: 8) } else { Text(title) }
        }
        .buttonStyle(.key(variant, size: .big))
        .accessibilityLabel(title)
        .accessibilityIdentifier(title)
    }
}

/// A small icon beside text that already says what it means, so VoiceOver skips it.
struct Glyph: View {
    var systemName: String
    var size: CGFloat
    var weight: Font.Weight

    /// Creates the icon.
    init(_ systemName: String, size: CGFloat = 15, weight: Font.Weight = .bold) {
        self.systemName = systemName
        self.size = size
        self.weight = weight
    }

    var body: some View {
        Image(systemName: systemName).font(.system(size: size, weight: weight)).accessibilityHidden(true)
    }
}

/// A quiet icon at the end of a row that does something to the row.
struct RowIcon: View {
    var systemName: String
    var label: String
    var color: Color
    var action: () async -> Void

    /// Creates the icon. The label is for VoiceOver and names the row, e.g. "Delete Travel".
    init(_ systemName: String, label: String, color: Color = Theme.ink, action: @escaping () async -> Void) {
        self.systemName = systemName
        self.label = label
        self.color = color
        self.action = action
    }

    var body: some View {
        Button { Task { await action() } } label: {
            Glyph(systemName, size: 16)
                .foregroundStyle(color)
                .frame(width: Metrics.minTap, height: Metrics.minTap)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(label)
    }
}

/// The last row of a group: a small sun key face with a plus, and what it adds.
struct AddRow: View {
    var title: String
    var action: () async -> Void

    /// Creates the row.
    init(_ title: String, action: @escaping () async -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button { Task { await action() } } label: {
            ListRow(title) {
                Glyph("plus", weight: .black)
                    .foregroundStyle(Theme.onSun)
                    .frame(width: 38, height: 38)
                    .inkBox(Theme.sun, radius: Metrics.Radius.avatar, line: Theme.keyLine)
            }
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityIdentifier(title)
    }
}

/// A line of running text that lines up with the text inside cards.
struct LooseText: View {
    var text: String

    /// Creates the line.
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .type(Typography.small)
            .foregroundStyle(Theme.mute)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textInset()
    }
}

/// How a day is written on the screens under More.
enum MoreDate {
    /// "Dec 22", with the year when it is not this one.
    static func day(_ date: Date, now: Date = Date()) -> String {
        let isThisYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
        let style = Date.FormatStyle(locale: Locale(identifier: "en_US")).month(.abbreviated).day()
        return date.formatted(isThisYear ? style : style.year())
    }
}

/// Checks shared by the forms.
enum FormCheck {
    /// Whether a text can be an email address. The server has the last word.
    static func isEmail(_ text: String) -> Bool { text.wholeMatch(of: /[^@\s]+@[^@\s]+\.[^@\s]+/) != nil }
}

extension String {
    /// The text without spaces and line breaks around it.
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
