//
// UploadReceiptView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Collects a receipt photo and its details, then uploads them from Home.
struct UploadReceiptView: View {
    @Environment(AppModel.self) private var app

    @State private var form = ReceiptForm()
    @State private var categories: [Category] = []
    @State private var labels: [LedgerLabel] = []
    @State private var hasStarted = false
    @State private var asksForPhoto = false

    var body: some View {
        FormPage(background: .white) {
            VStack(spacing: 0) {
                ReceiptTitle()
                HStack(alignment: .top, spacing: 20) {
                    ReceiptPhotoButton(jpeg: form.image?.jpeg) { asksForPhoto = true }
                        .photoSource(isPresented: $asksForPhoto, onPick: take)
                    ReceiptHint()
                }
                .padding(.top, 34)
                PickerField(label: "Category (optional)", buttonLabel: "Categories", action: pickCategory) {
                    ReceiptValue(label: "Category (optional)", text: form.category)
                }
                .padding(.top, 20)
                ReceiptNoteField(text: $form.note)
                if !labels.isEmpty {
                    ReceiptLabels(text: form.labelText, onPick: pickLabels).padding(.top, 20)
                }
                submitButton
            }
            // The hybrid places this page from the top of the screen instead of below the status bar.
            .padding(.top, -22)
        } footer: {
            BackFooter { app.router.back() }
        }
        .keyboardDoneButton()
        .onAppear(perform: start)
    }

    private var submitButton: some View {
        Button(action: submit) {
            HStack(spacing: 10) {
                Image(.upload)
                Text("SUBMIT RECEIPT").offset(y: 0.34)
            }
            .padding(.horizontal, 16)
        }
        .buttonStyle(GradientButtonStyle(gradient: .success, height: 50, glows: false, fillsWidth: false))
        .padding(.top, 30)
        .padding(.bottom, 4)
        .accessibilityLabel("Submit Receipt")
        .accessibilityIdentifier("submit")
    }

    /// Loads the pickers and the position once.
    private func start() {
        guard !hasStarted else { return }
        hasStarted = true
        Task { labels = (try? await app.api.labels()) ?? [] }
        Task { categories = (try? await app.api.categories(.expense)) ?? [] }
        Task { form.coordinate = await app.location.current() }
    }

    /// Shows the new photo in place of the button or the previous one.
    private func take(_ image: UploadImage?) {
        guard let image else {
            Task { await app.overlays.message("Oops!", "We could not read that photo. Please try another one.") }
            return
        }
        form.image = image
    }

    /// Offers the expense categories. A receipt is never income.
    private func pickCategory() {
        Task {
            let options = categories.map { PickerOption(value: $0.name, label: $0.name) }
            guard let name = await app.overlays.pickOne("Categories", options: options, selected: form.category, cancel: nil) else { return }
            form.category = name
        }
    }

    /// Offers the labels.
    private func pickLabels() {
        Task {
            let options = labels.map { PickerOption(value: $0.name, label: $0.name) }
            guard let names = await app.overlays.pickMany("Labels", options: options, selected: Set(form.labels)) else { return }
            form.labels = names
        }
    }

    /// Goes back to Home, where the upload runs.
    private func submit() {
        guard let upload = form.upload else {
            Task { await app.overlays.message("Oops!", "Please add a photo of your receipt.") }
            return
        }
        app.submitReceipt(upload)
    }
}
