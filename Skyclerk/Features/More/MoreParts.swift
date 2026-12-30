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

/// The main button of a form. It shows the spinner and ignores taps while its work runs.
struct SubmitKey: View {
    var title: String
    var variant: PillButtonStyle.Variant
    var action: () async -> Void

    @State private var isBusy = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.surface) private var surface

    /// Creates the button.
    init(_ title: String, variant: PillButtonStyle.Variant = .main, action: @escaping () async -> Void) {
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
            if isBusy {
                ButtonSpinner(size: 8).environment(\.surface, spinnerSurface)
            } else {
                Text(title)
            }
        }
        .buttonStyle(.pill(variant, size: .big))
        .accessibilityLabel(title)
        .accessibilityIdentifier(title)
    }

    /// The main button is dark on a light page and pale on a dark one, so its dots need colours the page's would not give.
    private var spinnerSurface: Surface {
        guard variant == .main else { return surface }
        return scheme == .dark ? .sun : .hero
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
struct RowAction: View {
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
                .frame(width: Metrics.minTap, height: Metrics.minTap, alignment: .trailing)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(label)
    }
}

/// The star at the end of a row that decides whether the row is listed first: yellow when it is on, an outline when not.
struct StarKey: View {
    var name: String
    var isOn: Bool
    var action: () async -> Void

    /// Creates the star. The name is that of the row, for VoiceOver.
    init(_ name: String, isOn: Bool, action: @escaping () async -> Void) {
        self.name = name
        self.isOn = isOn
        self.action = action
    }

    var body: some View {
        Button {
            Haptics.select()
            Task { await action() }
        } label: {
            ZStack {
                if isOn { Image(systemName: "star.fill").foregroundStyle(Theme.sun) }
                Image(systemName: "star").foregroundStyle(isOn ? Theme.ink : Theme.ink2)
            }
            .font(.system(size: 19, weight: .semibold))
            // As high as the row, so a tap just above or below the star does not land on the row.
            .frame(width: Metrics.minTap, alignment: .trailing)
            .frame(minHeight: Metrics.minTap, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityLabel(isOn ? "Remove the star from \(name)" : "Star \(name)")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// The last row of a group: the yellow dot that means Add everywhere, and what it adds.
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
                AddDot(size: 30)
            }
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityIdentifier(title)
    }
}

/// Lines of a paper form under a serif heading, with an optional hint below them.
struct FormSection<Fields: View>: View {
    var title: String?
    var hint: String?
    @ViewBuilder var fields: Fields

    /// Creates the section. Leave the title out where the headline of the screen already says what the fields are.
    init(_ title: String? = nil, hint: String? = nil, @ViewBuilder fields: () -> Fields) {
        self.title = title
        self.hint = hint
        self.fields = fields()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // As high as the heading of a `RowGroup`, so the two line up side by side.
            if let title { SectionLabel(title).frame(minHeight: 40, alignment: .bottom).padding(.bottom, 2) }
            RuledStack { fields }
            if let hint { LooseText(hint).padding(.top, 12) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A person in a hero: their picture as a sticker, their name and a quiet line under it.
struct HeroPerson: View {
    var name: String
    var detail: String
    var url: URL?
    /// Larger where the name is the headline of the screen.
    var style: TypeStyle

    /// Creates the person. An empty detail leaves its line out.
    init(_ name: String, detail: String, url: URL? = nil, style: TypeStyle = Typography.headline) {
        self.style = style
        self.name = name
        self.detail = detail
        self.url = url
    }

    var body: some View {
        HStack(spacing: 18) {
            Avatar(name: name, url: url, size: .large)
            VStack(alignment: .leading, spacing: 5) {
                Text(name).type(style).lineSpacing(-4).foregroundStyle(Theme.heroInk).lineLimit(3)
                if !detail.isEmpty {
                    Text(detail).type(Typography.body).foregroundStyle(Theme.heroInk2).lineLimit(2)
                }
            }
            .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 4)
        .padding(.top, 16)
    }
}

/// A dashed pill for something the app does not have yet. It is no button, so nobody waits for a tap to do something.
struct LaterChip: View {
    var text: String

    /// Creates the chip.
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .type(Typography.smallStrong)
            .foregroundStyle(Theme.ink2)
            .lineLimit(1)
            .padding(.horizontal, 15)
            .padding(.vertical, 7)
            .overlay { Capsule().strokeBorder(Theme.dashed, style: StrokeStyle(lineWidth: Metrics.Border.button, dash: [4, 3])) }
    }
}

/// A line of quiet running text beside a form or a list.
struct LooseText: View {
    var text: String

    /// Creates the line.
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .type(Typography.small)
            .foregroundStyle(Theme.ink2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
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
