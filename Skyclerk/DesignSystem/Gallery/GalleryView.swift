//
// GalleryView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import SwiftUI

/// Every shared component on one page, for checking them against the hybrid. Opened with `make gallery`.
struct GalleryView: View {
    @Environment(AppModel.self) private var app
    @State private var name = ""
    @State private var date = Date()

    var body: some View {
        VStack(spacing: 0) {
            HomeHeader(selection: .ledger, onSelect: { _ in }) {
                HStack(spacing: 10) {
                    Button("ADD INCOME") {}.buttonStyle(GradientButtonStyle(gradient: .success, height: 50, glows: false))
                    Button("ADD EXPENSE") {}.buttonStyle(GradientButtonStyle(gradient: .danger, height: 50, glows: false))
                }
                .padding(9)
            }
            LedgerColumnHeader {}
            AccountNameHeader(name: "Rose City Studio")
            FormPage(background: .popup) {
                FormCard {
                    FormTitle(text: Text("Add Income"), color: Palette.incomeTitle, icon: .addIncomeIconLarge)
                    PickerField(label: "Contact Name", buttonLabel: "Pick a contact", action: {}) {
                        FormTextField(label: "Contact Name", text: $name)
                    }
                    FormField(label: "Date") {
                        DateField(label: "Date", date: date) {
                            Task { if let day = await app.overlays.pickDate(date) { date = day } }
                        }
                    }
                    HStack {
                        TileButton(image: .note, caption: "Note", count: 1) {}
                        Spacer()
                        TileButton(image: .tags, caption: "Labels") {}
                        Spacer()
                        TileButton(image: .attach, caption: "Picture") {}
                    }
                    .padding(.vertical, 24)
                    overlayButtons
                    LoadMoreButton {}.padding(12).background(.white)
                }
            } footer: {
                BackFooter {}
            }
        }
    }

    private var overlayButtons: some View {
        VStack(spacing: 12) {
            demo("Message") { await app.overlays.message("Ledger Errors", "* The amount field is required.\n\n* Category name is required.\n\n* A company name or contact first and last name is required.", button: "Ok") }
            demo("Confirm") {
                _ = await app.overlays.confirm("Delete Ledger Entry", "Are you sure you want to delete this ledger entry?",
                                               cancel: "No, just joking.", confirm: "Yes, I am sure.")
            }
            demo("Prompt") {
                _ = await app.overlays.prompt("Ledger Note", fields: [AlertField(placeholder: "Enter a ledger note...")], confirm: "Add Note")
            }
            demo("Radio") {
                let names = ["Other Income", "Returns", "Sales"]
                _ = await app.overlays.pickOne("Categories", options: names.map { PickerOption(value: $0, label: $0) }, selected: "Sales")
            }
            demo("Checkboxes") {
                let names = (1...8).map { "Label \($0)" }
                _ = await app.overlays.pickMany("Labels", options: names.map { PickerOption(value: $0, label: $0) }, selected: ["Label 2"])
            }
            demo("Loading") { await app.overlays.withLoading("Uploading Image...") { try? await Task.sleep(for: .seconds(3)) } }
            demo("Toast") { app.overlays.toast("Your ledger entry has been saved.") }
        }
    }

    /// A button that runs one overlay.
    private func demo(_ title: String, _ action: @escaping () async -> Void) -> some View {
        Button(title) { Task { await action() } }
            .buttonStyle(GradientButtonStyle(gradient: .light))
            .accessibilityIdentifier("gallery-\(title)")
    }
}
#endif
