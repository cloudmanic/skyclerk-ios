//
// OverlayHost.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Draws what `OverlayCenter` holds. There is one, above the whole app and its sheets.
struct OverlayHost: View {
    var center: OverlayCenter

    var body: some View {
        ZStack {
            ForEach(center.items) { item in
                switch item.layer {
                case let .alert(model):
                    Scrim { model.close(nil) }
                    DialogCard(model: model).transition(.scale(scale: 0.92).combined(with: .opacity))
                case let .picker(model):
                    Scrim { model.close(confirmed: false) }
                    PickerCard(model: model)
                case let .datePicker(model):
                    Scrim { model.close(nil) }
                    DateCard(model: model)
                case let .loading(text):
                    Scrim()
                    LoadingCard(text: text).transition(.scale(scale: 0.92).combined(with: .opacity))
                }
            }
            if let toast = center.toast {
                ToastBar(text: toast.text)
                    .id(toast.id)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }
}

/// The message bar at the top of the screen.
struct ToastBar: View {
    var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark").font(.system(size: 13, weight: .black)).foregroundStyle(Theme.onSun)
                .frame(width: 24, height: 24)
                .background(Theme.sun, in: RoundedRectangle(cornerRadius: 7))
                .accessibilityHidden(true)
            Text(text).type(Typography.small).fontWeight(.semibold).foregroundStyle(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: 520, alignment: .leading)
        .inkBox(Theme.till, radius: Metrics.Radius.field, line: Theme.tillEdge)
        .background { RoundedRectangle(cornerRadius: Metrics.Radius.field).fill(Theme.keyLine).offset(y: 3) }
        .padding(.horizontal, Metrics.gutter)
        .padding(.top, 6)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("toast")
    }
}

/// The dark card with the spinner that covers the screen while something is saved or sent.
struct LoadingCard: View {
    var text: String

    var body: some View {
        HStack(spacing: 14) {
            KeySpinner()
            Text(text).type(Typography.bodyStrong).foregroundStyle(.white)
        }
        .padding(.horizontal, 22)
        .frame(minHeight: 64)
        .inkBox(Theme.till, line: Theme.tillEdge)
        .background { RoundedRectangle(cornerRadius: Metrics.Radius.card).fill(Theme.keyLine).offset(y: 5) }
        .padding(32)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("loading")
    }
}

/// A message, a question or a prompt: a card in the middle with its keys along the bottom.
struct DialogCard: View {
    @Bindable var model: AlertModel

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22)
        VStack(alignment: .leading, spacing: 0) {
            Text(model.title)
                .type(Typography.cardTitle)
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("dialog-title")
            if let message = model.message, !message.isEmpty {
                Text(message)
                    .type(Typography.body)
                    .foregroundStyle(Theme.ink2)
                    .padding(.top, 8)
                    .accessibilityIdentifier("dialog-message")
            }
            if !model.fields.isEmpty {
                VStack(spacing: 12) {
                    ForEach(model.fields.indices, id: \.self) { index in
                        let field = model.fields[index]
                        TextEntryField(field.placeholder, text: $model.fields[index].text,
                                       kind: field.style == .email ? .email : field.style == .password ? .password : .text)
                    }
                }
                .padding(.top, 14)
            }
            HStack(spacing: 10) {
                ForEach(model.buttons.indices, id: \.self) { index in
                    let isMain = index == model.buttons.count - 1
                    Button(model.buttons[index]) {
                        if isMain, model.cancelIndex != index { Haptics.select() }
                        model.close(index)
                    }
                    .buttonStyle(.key(isMain ? (model.isDestructive ? .danger : .sun) : .plain, fills: true))
                    .accessibilityIdentifier("dialog-button-\(index)")
                }
            }
            .padding(.top, 20)
        }
        .padding(20)
        .frame(maxWidth: 380, alignment: .leading)
        .background(Theme.card, in: shape)
        .overlay { shape.strokeBorder(Theme.line, lineWidth: Metrics.Border.key) }
        .background { shape.fill(Theme.keyLine).offset(y: 6) }
        .padding(24)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("dialog")
    }
}

/// A list to pick one or several from, with a search box for long lists and a row that adds what was typed.
struct PickerCard: View {
    @Bindable var model: PickerModel

    var body: some View {
        FloatingCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(model.title).type(Typography.cardTitle).foregroundStyle(Theme.ink).textInset()
                    .accessibilityAddTraits(.isHeader)
                if model.showsSearch {
                    SearchField(text: $model.query, prompt: model.addNoun == nil ? "Search" : "Search or add new") {
                        Task { await model.addTyped() }
                    }
                }
                list
                keys
            }
            .padding(.horizontal, Metrics.gutter)
            .padding(.top, 22)
            .padding(.bottom, 12)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("picker")
    }

    /// The rows, scrolling when there are many.
    private var list: some View {
        ScrollView {
            GroupCard {
                if model.offersAdd, let noun = model.addNoun {
                    Button { Task { await model.addTyped() } } label: {
                        ListRow("Add \(noun) “\(model.trimmedQuery)”") {
                            if model.isAdding { KeySpinner(size: 7).frame(width: 26) } else {
                                Image(systemName: "plus").font(.system(size: 14, weight: .black)).foregroundStyle(Theme.onSun)
                                    .frame(width: 26, height: 26)
                                    .inkBox(Theme.sun, radius: 7, line: Theme.keyLine)
                            }
                        }
                    }
                    .buttonStyle(RowButtonStyle())
                    .accessibilityIdentifier("picker-add")
                }
                ForEach(model.matches, id: \.self) { index in
                    let row = model.rows[index]
                    let isOn = model.selected.contains(index)
                    Button {
                        Haptics.select()
                        model.tap(index)
                    } label: {
                        ListRow(row.label, subtitle: row.detail) {
                            CheckMark(isOn: isOn, isRound: !model.allowsMany)
                        }
                    }
                    .buttonStyle(RowButtonStyle())
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
                if model.matches.isEmpty, !model.offersAdd {
                    Text("Nothing matches.").type(Typography.small).foregroundStyle(Theme.mute)
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
            }
            .padding(.bottom, 2)
        }
        .frame(maxHeight: 380)
        .scrollBounceBehavior(.basedOnSize)
    }

    /// Cancel, and Done when several can be chosen.
    private var keys: some View {
        HStack(spacing: 10) {
            Button("Cancel") { model.close(confirmed: false) }
                .buttonStyle(.key(.plain, size: .big, fills: model.allowsMany ? false : true))
                .accessibilityIdentifier("picker-cancel")
            if model.allowsMany {
                Button(model.confirmTitle) { model.close(confirmed: true) }
                    .buttonStyle(.key(.sun, size: .big))
                    .accessibilityIdentifier("picker-confirm")
            }
        }
    }
}

/// A calendar to pick a day from.
struct DateCard: View {
    @Bindable var model: DatePickerModel

    var body: some View {
        FloatingCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(model.title).type(Typography.cardTitle).foregroundStyle(Theme.ink).textInset()
                    .accessibilityAddTraits(.isHeader)
                DatePicker("", selection: $model.date, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .tint(Theme.ink)
                    .padding(.horizontal, 6)
                    .inkBox()
                HStack(spacing: 10) {
                    Button("Cancel") { model.close(nil) }.buttonStyle(.key(.plain, size: .big, fills: false))
                    Button("Today") { model.date = Date() }.buttonStyle(.key(.plain, size: .big, fills: false))
                    Button("Choose") { model.close(model.date) }.buttonStyle(.key(.sun, size: .big))
                        .accessibilityIdentifier("date-confirm")
                }
                .padding(.top, 6)
            }
            .padding(.horizontal, Metrics.gutter)
            .padding(.top, 22)
            .padding(.bottom, 12)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("date-picker")
    }
}
