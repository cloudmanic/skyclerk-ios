//
// Inputs.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// A choice in `SegmentedKeys`.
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

/// A row of joined keys where one is chosen, e.g. All / Income / Expense.
struct SegmentedKeys<Value: Hashable>: View {
    @Binding var selection: Value
    var segments: [Segment<Value>]
    /// Whether the segments share all the width offered.
    var fills: Bool

    /// Creates the control.
    init(selection: Binding<Value>, segments: [Segment<Value>], fills: Bool = false) {
        _selection = selection
        self.segments = segments
        self.fills = fills
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(segments.enumerated()), id: \.element.id) { index, segment in
                if index > 0 { Theme.line.frame(width: Metrics.Border.card) }
                let isOn = segment.value == selection
                Button {
                    guard !isOn else { return }
                    selection = segment.value
                    Haptics.select()
                } label: {
                    Text(segment.label)
                        .type(Typography.smallStrong.sized(14))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(isOn ? Theme.onInk : Theme.ink)
                        .padding(.horizontal, 12)
                        .frame(minWidth: 48, maxWidth: fills ? .infinity : nil, minHeight: 48)
                        .background(isOn ? Theme.inkFace : Theme.card)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .fixedSize(horizontal: !fills, vertical: true)
        .inkBox(radius: Metrics.Radius.field)
        .motion(Motion.quick, value: selection)
    }
}

/// The search box. Reports the text as it is typed and when the search key is pressed.
struct SearchField: View {
    @Binding var text: String
    var prompt: String
    var onSubmit: () -> Void

    @FocusState private var isFocused: Bool

    /// Creates a search box.
    init(text: Binding<String>, prompt: String = "Search", onSubmit: @escaping () -> Void = {}) {
        _text = text
        self.prompt = prompt
        self.onSubmit = onSubmit
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.ink)
                .accessibilityHidden(true)
            TextField("", text: $text, prompt: Text(prompt).foregroundStyle(Theme.mute))
                .type(Typography.field.sized(15))
                .foregroundStyle(Theme.ink)
                .tint(Theme.ink)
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
                        .foregroundStyle(Theme.mute)
                        .frame(width: 36, height: Metrics.minTap)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, text.isEmpty ? 12 : 2)
        .frame(minHeight: 48)
        .fieldBox(isFocused: isFocused)
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
    }
}

extension View {
    /// The bordered box of a field. A focused field stands on a sun shadow.
    func fieldBox(isFocused: Bool = false, hasError: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.Radius.field)
        return background(Theme.card, in: shape)
            .overlay { shape.strokeBorder(hasError ? Theme.red : isFocused ? Theme.keyLine : Theme.line, lineWidth: Metrics.Border.card) }
            .background { shape.fill(isFocused ? Theme.sun : .clear).offset(y: 3) }
            .motion(Motion.quick, value: isFocused)
    }
}

/// A field with its small label above and an optional problem below.
struct FieldRow<Content: View>: View {
    var label: String
    var problem: String?
    @ViewBuilder var content: Content

    /// Creates a labelled field.
    init(_ label: String, problem: String? = nil, @ViewBuilder content: () -> Content) {
        self.label = label
        self.problem = problem
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).type(Typography.labelSmall).foregroundStyle(Theme.mute).padding(.leading, 2).accessibilityHidden(true)
            content
            if let problem {
                Text(problem).type(Typography.meta).foregroundStyle(Theme.red).padding(.leading, 2)
            }
        }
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
        FieldRow(label, problem: problem) {
            HStack(spacing: 4) {
                input
                    .type(Typography.field)
                    .foregroundStyle(Theme.ink)
                    .tint(Theme.ink)
                    .focused($isFocused)
                    .accessibilityLabel(label)
                    .accessibilityIdentifier(label)
                if isSecret {
                    Button { showsPassword.toggle() } label: {
                        Image(systemName: showsPassword ? "eye.slash" : "eye")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Theme.mute)
                            .frame(width: Metrics.minTap, height: Metrics.minTap)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(showsPassword ? "Hide password" : "Show password")
                }
            }
            .padding(.leading, 14)
            .padding(.trailing, isSecret ? 2 : 14)
            .frame(minHeight: 52)
            .fieldBox(isFocused: isFocused, hasError: problem != nil)
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
        }
    }

    private var isSecret: Bool { kind == .password || kind == .newPassword }

    /// The system field for this kind. A hidden password uses the secure one, so iOS never shows or suggests it.
    @ViewBuilder private var input: some View {
        let hint = Text(prompt).foregroundStyle(Theme.mute)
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

/// The amount of an entry: big, monospaced, with the sign the entry will get.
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
        FieldRow(label, problem: problem) {
            HStack(spacing: 2) {
                Text(prefix).foregroundStyle(kind == .income ? Theme.green : Theme.ink).accessibilityHidden(true)
                TextField("", text: $text, prompt: Text("0.00").foregroundStyle(Theme.mute))
                    .keyboardType(.decimalPad)
                    .foregroundStyle(kind == .income ? Theme.green : Theme.ink)
                    .tint(Theme.ink)
                    .focused($isFocused)
                    .accessibilityLabel(label)
                    .accessibilityIdentifier(label)
            }
            .type(Typography.moneyBig.sized(28))
            .padding(.horizontal, 14)
            .frame(minHeight: 64)
            .fieldBox(isFocused: isFocused, hasError: problem != nil)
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
        FieldRow(label) {
            TextField("", text: $text, prompt: Text(prompt).foregroundStyle(Theme.mute), axis: .vertical)
                .lineLimit(3...8)
                .type(Typography.field.sized(15))
                .foregroundStyle(Theme.ink)
                .tint(Theme.ink)
                .focused($isFocused)
                .accessibilityLabel(label)
                .accessibilityIdentifier(label)
                .padding(14)
                .frame(minHeight: 92, alignment: .topLeading)
                .fieldBox(isFocused: isFocused)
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

    /// Creates a picker field. A nil or empty value shows the placeholder.
    init(_ label: String, value: String?, placeholder: String = "Choose", icon: String = "chevron.up.chevron.down",
         problem: String? = nil, action: @escaping () -> Void) {
        self.label = label
        self.value = value
        self.placeholder = placeholder
        self.icon = icon
        self.problem = problem
        self.action = action
    }

    var body: some View {
        FieldRow(label, problem: problem) {
            Button(action: action) {
                HStack(spacing: 8) {
                    let hasValue = value?.isEmpty == false
                    Text(hasValue ? value ?? "" : placeholder)
                        .type(Typography.field)
                        .foregroundStyle(hasValue ? Theme.ink : Theme.mute)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: icon).font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.ink)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 52)
                .fieldBox(hasError: problem != nil)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressDimStyle())
            .accessibilityLabel(label)
            .accessibilityValue(value ?? "")
            .accessibilityIdentifier(label)
        }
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
        PickerRow(label, value: date.formatted(.dateTime.month(.abbreviated).day().year()), icon: "calendar", action: action)
    }
}

/// A switch with its label, in the look: a bordered track and a square knob that turns sun when on.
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
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).type(Typography.bodyStrong).foregroundStyle(Theme.ink)
                    if let detail { Text(detail).type(Typography.meta).foregroundStyle(Theme.mute) }
                }
                Spacer(minLength: 8)
                track
            }
            .frame(minHeight: Metrics.minTap)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isButton)
    }

    /// The track and its knob.
    private var track: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(isOn ? Theme.sun : Theme.card)
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(isOn ? Theme.keyLine : Theme.line, lineWidth: Metrics.Border.card) }
            .frame(width: 54, height: 32)
            .overlay(alignment: isOn ? .trailing : .leading) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(isOn ? Theme.onSun : Theme.mute)
                    .frame(width: 20, height: 20)
                    .padding(.horizontal, 6)
            }
            .motion(Motion.quick, value: isOn)
    }
}

/// A tick box with its label. Also the mark inside multi-choice pickers.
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

/// The box of a tick box, or the dot of a single choice.
struct CheckMark: View {
    var isOn: Bool
    /// Round for "one of these", square for "any of these".
    var isRound = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: isRound ? 13 : 7)
        shape
            .fill(isOn ? Theme.sun : Theme.card)
            .overlay { shape.strokeBorder(isOn ? Theme.keyLine : Theme.line, lineWidth: Metrics.Border.card) }
            .frame(width: 26, height: 26)
            .overlay {
                if isOn {
                    Image(systemName: "checkmark").font(.system(size: 13, weight: .black)).foregroundStyle(Theme.onSun)
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                }
            }
            .motion(Motion.stamp, value: isOn)
            .accessibilityHidden(true)
    }
}

/// Dims what is pressed. For rows and fields that act as buttons but are not keys.
struct PressDimStyle: ButtonStyle {
    /// Draws the label, dimmed while pressed.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}
