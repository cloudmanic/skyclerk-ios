//
// LabelsView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Picks and creates labels for the entry being added. Writes to `app.draft.labels` on save.
struct LabelsView: View {
    let kind: EntryKind
    @Environment(AppModel.self) private var app

    @State private var labels: [LedgerLabel] = []
    @State private var newLabel = ""
    @State private var isAdding = false
    /// Nil until the user changes something.
    @State private var changed: LabelSelection?

    var body: some View {
        FormPage(background: .popup) {
            FormCard {
                FormTitle(text: Text("Add Labels"), color: kind == .income ? Palette.incomeTitle : Palette.expenseTitle)
                PickerField(label: "Add New Label", buttonLabel: "Add label", action: { Task { await add() } }) {
                    FormTextField(label: "Add New Label", text: $newLabel).plainTyping()
                }
                // The hybrid cuts the button's glow off at the edge of the form.
                .clipped()
                .padding(.top, -1)
                VStack(spacing: 5) {
                    ForEach(labels) { label in
                        LabelRow(name: label.name, isOn: selection.contains(label)) { toggle(label) }
                    }
                }
                saveButton
            }
        } footer: {
            BackFooter { app.router.back() }
        }
        .keyboardDoneButton()
        .task { await load() }
    }

    private var selection: LabelSelection { changed ?? LabelSelection(labels: app.draft.labels) }

    private var saveButton: some View {
        Button(action: save) {
            HStack(spacing: 5) {
                Image(.saveLabel)
                Text("SAVE LABEL").offset(y: 0.67)
            }
        }
        .buttonStyle(GradientButtonStyle(gradient: .lightGray, glows: false))
        .offset(x: 0.4)
        .containerRelativeFrame(.horizontal) { width, _ in max(0, width - 64) * 0.7 }
        .padding(.top, 20)
        .padding(.bottom, 4)
        .accessibilityLabel("Save Label")
    }

    /// Loads the list, and says why when that fails.
    private func load() async {
        do {
            labels = try await app.api.labels()
        } catch {
            guard !Task.isCancelled else { return }
            await app.overlays.message("Oops!", error.userMessage)
        }
    }

    /// Creates the typed label, ticks it and shows it in the list. Taps while it is being created are ignored.
    private func add() async {
        guard !isAdding else { return }
        isAdding = true
        defer { isAdding = false }
        do {
            let label = try await app.api.createLabel(name: newLabel)
            newLabel = ""
            var next = selection
            next.add(label)
            changed = next
            await load()
        } catch {
            await app.overlays.message("Oops!", error.userMessage)
        }
    }

    /// Ticks or unticks a row.
    private func toggle(_ label: LedgerLabel) {
        var next = selection
        next.toggle(label)
        withAnimation(.easeInOut(duration: 0.3)) { changed = next }
    }

    /// Hands the ticked labels to the entry.
    private func save() {
        app.draft.labels = selection.labels
        app.router.back()
    }
}

/// One label with its check mark.
private struct LabelRow: View {
    var name: String
    var isOn: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(name).ionicFont(16, .semibold).foregroundStyle(Palette.formLabel).lineLimit(1)
                Spacer(minLength: 0)
                Image(isOn ? .checkLight : .checkDark).offset(y: 0.34).frame(width: 44)
            }
            .padding(.leading, 16)
            .frame(height: 44)
            .background(isOn ? Palette.checkRowSelected : Palette.checkRow, in: .rect(cornerRadius: 5, style: .circular))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("label-\(name)")
    }
}
