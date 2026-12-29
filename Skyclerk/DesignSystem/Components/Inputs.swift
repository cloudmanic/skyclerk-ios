//
// Inputs.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// A choice in `WordTabs`.
struct Segment<Value: Hashable>: Identifiable {
    var value: Value
    var label: String

    var id: Value { value }

    /// Creates a choice.
    init(_ value: Value, _ label: String) {
        self.value = value
        self.label = label
    }
}

/// A row of words where one is chosen, e.g. All / Income / Expenses.
struct WordTabs<Value: Hashable>: View {
    /// How the chosen word is shown.
    enum Style: Sendable {
        /// Heavy serif words, the chosen one under the highlighter. For filters on the page.
        case marker
        /// Plain words, the chosen one circled in pen. For the period in a hero.
        case loop
        /// Serif words, the chosen one circled in pen. For the kind of an entry in a hero.
        case bigLoop
    }

    @Binding var selection: Value
    var segments: [Segment<Value>]
    var style: Style
    /// Whether the words share all the width offered.
    var fills: Bool

    @Environment(\.surface) private var surface

    /// Creates the control.
    init(selection: Binding<Value>, segments: [Segment<Value>], style: Style = .marker, fills: Bool = false) {
        _selection = selection
        self.segments = segments
        self.style = style
        self.fills = fills
    }

    var body: some View {
        HStack(spacing: style == .marker ? 6 : 2) {
            ForEach(segments) { segment in
                let isOn = segment.value == selection
                Button {
                    guard !isOn else { return }
                    selection = segment.value
                    Haptics.select()
                } label: {
                    word(segment.label, isOn: isOn)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: fills ? .infinity : nil, minHeight: Metrics.minTap)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressDimStyle())
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        // The first word starts at the text edge, not its padding.
        .padding(.leading, fills ? 0 : style == .marker ? -8 : -13)
        .fixedSize(horizontal: !fills, vertical: true)
        .motion(Motion.quick, value: selection)
    }

    /// One word in its style, with its mark when it is the chosen one.
    @ViewBuilder private func word(_ label: String, isOn: Bool) -> some View {
        switch style {
        case .marker:
            Text(label).type(Typography.choice).foregroundStyle(isOn ? Theme.onSun : surface.ink2)
                .marked(isOn: isOn, outset: 6)
                .padding(.horizontal, 8)
        case .loop:
            Text(label).type(Typography.bodyStrong).foregroundStyle(surface.ink)
                .padding(.horizontal, 13)
                .frame(height: 30)
                .looped(isOn)
        case .bigLoop:
            Text(label).type(Typography.choice.sized(22).weighted(isOn ? 800 : 600)).foregroundStyle(surface.ink)
                .padding(.horizontal, 13)
                .frame(height: 40)
                .looped(isOn, weight: 1)
        }
    }
}

/// The search box. Reports the text as it is typed and when the search key is pressed.
struct SearchField: View {
    @Binding var text: String
    var prompt: String
    var onSubmit: () -> Void

    @FocusState private var isFocused: Bool
    @Environment(\.surface) private var surface

    /// Creates a search box.
    init(text: Binding<String>, prompt: String = "Search", onSubmit: @escaping () -> Void = {}) {
        _text = text
        self.prompt = prompt
        self.onSubmit = onSubmit
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(surface.fieldInk)
                .accessibilityHidden(true)
            TextField("", text: $text, prompt: Text(prompt).foregroundStyle(surface.fieldInk.opacity(0.8)))
                .type(Typography.body)
                .foregroundStyle(surface.fieldInk)
                .tint(Theme.pen)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($isFocused)
                .onSubmit(onSubmit)
                .accessibilityLabel(prompt)
            if !text.isEmpty {
                Button {
                    text = ""
                    onSubmit()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(surface.fieldInk.opacity(0.7))
                        .frame(width: 36, height: Metrics.minTap)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, text.isEmpty ? 14 : 2)
        .frame(minHeight: 46)
        .background(surface.field)
        .overlay { Rectangle().strokeBorder(isFocused ? Theme.pen : surface == .paper ? Theme.rule : .clear, lineWidth: isFocused ? 2 : 1) }
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
        .motion(Motion.quick, value: isFocused)
    }
}

/// A field as a line of a paper form: its quiet italic label in front, the value after it and an optional problem below.
/// Put fields in a `RuledStack`, which draws the line under each.
struct FieldRow<Content: View>: View {
    var label: String
    var problem: String?
    /// Draws the pen line under the field that is being typed in.
    var isFocused: Bool
    @ViewBuilder var content: Content

    /// Creates a labelled field.
    init(_ label: String, problem: String? = nil, isFocused: Bool = false, @ViewBuilder content: () -> Content) {
        self.label = label
        self.problem = problem
        self.isFocused = isFocused
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .center, spacing: 10) {
                Text(label).type(Typography.label).foregroundStyle(problem == nil ? Theme.ink2 : Theme.red)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .frame(width: Metrics.labelWidth - 10, alignment: .leading)
                    .accessibilityHidden(true)
                content.frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 56)
            if let problem {
                Text(problem).type(Typography.meta).foregroundStyle(Theme.red)
                    .padding(.leading, Metrics.labelWidth)
                    .padding(.bottom, 9)
            }
        }
        .overlay(alignment: .bottom) {
            (isFocused ? Theme.pen : problem != nil ? Theme.red : .clear).frame(height: 2).offset(y: 1).accessibilityHidden(true)
        }
        .motion(Motion.quick, value: isFocused)
    }
}

/// A one-line text field in the look.
struct TextEntryField: View {
    /// What is typed, which decides the keyboard, masking and autofill.
    enum Kind: Sendable {
        case text
        case name
        case email
        case password
        case newPassword
        case number
    }

    var label: String
    @Binding var text: String
    var prompt: String
    var kind: Kind
    var problem: String?

    @FocusState private var isFocused: Bool
    @State private var showsPassword = false

    /// Creates a field. The label is also its accessibility label and identifier.
    init(_ label: String, text: Binding<String>, prompt: String = "", kind: Kind = .text, problem: String? = nil) {
        self.label = label
        _text = text
        self.prompt = prompt
        self.kind = kind
        self.problem = problem
    }

    var body: some View {
        FieldRow(label, problem: problem, isFocused: isFocused) {
            HStack(spacing: 4) {
                input
                    .type(Typography.field)
                    .foregroundStyle(Theme.ink)
                    .tint(Theme.pen)
                    .focused($isFocused)
                    .accessibilityLabel(label)
                    .accessibilityIdentifier(label)
                if isSecret {
                    Button { showsPassword.toggle() } label: {
                        Image(systemName: showsPassword ? "eye.slash" : "eye")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.ink2)
                            .frame(width: Metrics.minTap, height: Metrics.minTap)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(showsPassword ? "Hide password" : "Show password")
                }
            }
            .frame(minHeight: 52)
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
        }
    }

    private var isSecret: Bool { kind == .password || kind == .newPassword }

    /// The system field for this kind. A hidden password uses the secure one, so iOS never shows or suggests it.
    @ViewBuilder private var input: some View {
        let hint = Text(prompt).font(Typography.body.font(.large)).foregroundStyle(Theme.ink2)
        switch kind {
        case .password, .newPassword:
            Group {
                if showsPassword { TextField("", text: $text, prompt: hint) } else { SecureField("", text: $text, prompt: hint) }
            }
            .textContentType(kind == .password ? .password : .newPassword)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        case .email:
            TextField("", text: $text, prompt: hint)
                .keyboardType(.emailAddress)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        case .name:
            TextField("", text: $text, prompt: hint).textInputAutocapitalization(.words).autocorrectionDisabled()
        case .number:
            TextField("", text: $text, prompt: hint).keyboardType(.numberPad)
        case .text:
            TextField("", text: $text, prompt: hint)
        }
    }
}

/// The amount of an entry as a line of a form, with the sign the entry will get. A hero uses `FigureField` instead.
struct AmountField: View {
    var label: String
    @Binding var text: String
    /// Decides the sign and colour in front. Nil shows only the currency sign.
    var kind: EntryKind?
    var problem: String?

    @FocusState private var isFocused: Bool
    @Environment(\.moneyAccount) private var account

    /// Creates an amount field.
    init(_ label: String = "Amount", text: Binding<String>, kind: EntryKind? = nil, problem: String? = nil) {
        self.label = label
        _text = text
        self.kind = kind
        self.problem = problem
    }

    var body: some View {
        FieldRow(label, problem: problem, isFocused: isFocused) {
            HStack(spacing: 2) {
                Text(prefix).accessibilityHidden(true)
                TextField("", text: $text, prompt: Text("0.00").foregroundStyle(Theme.ink2))
                    .keyboardType(.decimalPad)
                    .tint(Theme.pen)
                    .focused($isFocused)
                    .accessibilityLabel(label)
                    .accessibilityIdentifier(label)
            }
            .type(Typography.moneyBig.sized(28))
            .foregroundStyle(kind == .income ? Theme.green : kind == .expense ? Theme.red : Theme.ink)
            .frame(minHeight: 60)
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
        }
    }

    /// The sign and currency in front of the digits.
    private var prefix: String {
        let symbol = Money.symbol(in: account)
        return switch kind {
        case .income: "+\(symbol)"
        case .expense: "\u{2212}\(symbol)"
        case nil: symbol
        }
    }
}

/// A text field that grows with what is written, for notes.
struct NoteField: View {
    var label: String
    @Binding var text: String
    var prompt: String

    @FocusState private var isFocused: Bool

    /// Creates a note field.
    init(_ label: String = "Note", text: Binding<String>, prompt: String = "") {
        self.label = label
        _text = text
        self.prompt = prompt
    }

    var body: some View {
        FieldRow(label, isFocused: isFocused) {
            TextField("", text: $text, prompt: Text(prompt).font(Typography.body.font(.large)).foregroundStyle(Theme.ink2), axis: .vertical)
                .lineLimit(1...8)
                .type(Typography.field)
                .foregroundStyle(Theme.ink)
                .tint(Theme.pen)
                .focused($isFocused)
                .accessibilityLabel(label)
                .accessibilityIdentifier(label)
                .padding(.vertical, 16)
                .contentShape(Rectangle())
                .onTapGesture { isFocused = true }
        }
    }
}

/// A field that opens a picker instead of the keyboard: a category, a contact, a date.
struct PickerRow: View {
    var label: String
    var value: String?
    var placeholder: String
    var icon: String
    var problem: String?
    var action: () -> Void

    /// Creates a picker field. A nil or empty value shows the placeholder, written as a link.
    init(_ label: String, value: String?, placeholder: String = "Choose", icon: String = "chevron.right",
         problem: String? = nil, action: @escaping () -> Void) {
        self.label = label
        self.value = value
        self.placeholder = placeholder
        self.icon = icon
        self.problem = problem
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            FieldRow(label, problem: problem) {
                HStack(spacing: 8) {
                    let hasValue = value?.isEmpty == false
                    Text(hasValue ? value ?? "" : placeholder)
                        .type(hasValue ? Typography.field : Typography.bodyStrong)
                        .foregroundStyle(hasValue ? Theme.ink : Theme.pen)
                        .lineLimit(1)
                        // A year cut off a date makes it useless, so a narrow column shrinks the value first.
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    Image(systemName: icon).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.ink2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityLabel(label)
        .accessibilityValue(value ?? "")
        .accessibilityIdentifier(label)
    }
}

/// A date field. Tapping it should open `app.overlays.pickDate`.
struct DateRow: View {
    var label: String
    var date: Date
    var action: () -> Void

    /// Creates a date field.
    init(_ label: String = "Date", date: Date, action: @escaping () -> Void) {
        self.label = label
        self.date = date
        self.action = action
    }

    var body: some View {
        PickerRow(label, value: date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()), action: action)
    }
}

/// A setting that is on or off, with its label: a box that gets a pen tick.
struct ToggleRow: View {
    var label: String
    var detail: String?
    @Binding var isOn: Bool

    /// Creates a switch.
    init(_ label: String, detail: String? = nil, isOn: Binding<Bool>) {
        self.label = label
        self.detail = detail
        _isOn = isOn
    }

    var body: some View {
        Button {
            isOn.toggle()
            Haptics.select()
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(label).type(Typography.bodyStrong).foregroundStyle(Theme.ink)
                    if let detail { Text(detail).type(Typography.meta).foregroundStyle(Theme.ink2) }
                }
                Spacer(minLength: 8)
                CheckMark(isOn: isOn)
            }
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isButton)
    }
}

/// A tick box with its label.
struct CheckboxRow: View {
    var label: String
    @Binding var isOn: Bool

    /// Creates a tick box.
    init(_ label: String, isOn: Binding<Bool>) {
        self.label = label
        _isOn = isOn
    }

    var body: some View {
        Button {
            isOn.toggle()
            Haptics.select()
        } label: {
            HStack(spacing: 12) {
                CheckMark(isOn: isOn)
                Text(label).type(Typography.bodyStrong).foregroundStyle(Theme.ink)
                Spacer(minLength: 0)
            }
            .frame(minHeight: Metrics.minTap)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// The box of a tick box, or the ring of a single choice. The tick is made in pen and runs over the edge.
struct CheckMark: View {
    var isOn: Bool
    /// Round for "one of these", square for "any of these".
    var isRound = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: isRound ? 12 : 3)
        shape
            .strokeBorder(Theme.rule2.opacity(isOn ? 1 : 0.55), lineWidth: Metrics.Border.button)
            .frame(width: 24, height: 24)
            .overlay {
                if isOn {
                    PenSign(.tick, size: 26).offset(x: 3, y: -4)
                        .transition(.scale(scale: 0.4, anchor: .bottomLeading).combined(with: .opacity))
                }
            }
            .motion(Motion.mark, value: isOn)
            .accessibilityHidden(true)
    }
}
