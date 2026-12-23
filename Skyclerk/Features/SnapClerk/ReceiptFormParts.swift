//
// ReceiptFormParts.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The gray title with the receipt icon.
struct ReceiptTitle: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(.receiptGray).resizable().frame(width: 34, height: 34)
            Text("Upload Receipt").ionicFont(30, .bold).foregroundStyle(Palette.uploadText).offset(y: 0.34)
        }
        .frame(height: 36)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The big "Add receipt" button, or the chosen photo. Both open the photo chooser.
struct ReceiptPhotoButton: View {
    var jpeg: Data?
    var action: () -> Void

    private static let width: CGFloat = 142.5

    var body: some View {
        if let photo = jpeg.flatMap(UIImage.init(data:)) {
            Button(action: action) {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFit()
                    .frame(width: Self.width)
                    .clipShape(.rect(cornerRadius: 8, style: .circular))
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
                    // The hybrid cuts the shadow off at the left edge.
                    .mask { Rectangle().padding([.top, .trailing, .bottom], -20) }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Receipt photo")
            .accessibilityIdentifier("receipt-photo")
        } else {
            Button(action: action) {
                VStack(spacing: 15) {
                    Image(.cameraGraphic).frame(width: 70, height: 60)
                    Text("Add receipt").offset(y: 0.67).frame(height: 18)
                }
            }
            .buttonStyle(GradientButtonStyle(gradient: .lightGray, height: 130, weight: .semibold, ink: Palette.uploadButtonText, glows: false))
            .padding(.horizontal, 2)
            .padding(.vertical, 4)
            .frame(width: Self.width)
            .accessibilityLabel("Add receipt")
        }
    }
}

/// What happens with the photo. Two texts of fixed height keep the lines on the hybrid's 21-point grid.
struct ReceiptHint: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 21) {
            Text("Just snap a photo of your receipt and we'll pull out the details.")
                .fixedSize(horizontal: false, vertical: true)
                .frame(height: 63, alignment: .topLeading)
            Text("The receipt will be added to your ledger.")
                .fixedSize(horizontal: false, vertical: true)
                .frame(height: 42, alignment: .topLeading)
        }
        .ionicFont(18, .bold)
        .textRenderer(HintLines())
        .foregroundStyle(Palette.uploadText)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Draws lines 21 points apart instead of the system's 21.5, which line spacing can only widen.
private struct HintLines: TextRenderer {
    /// Moves each line up by half a point more than the one above it.
    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for (index, line) in layout.enumerated() {
            var shifted = context
            shifted.translateBy(x: 0, y: -0.5 * CGFloat(index))
            shifted.draw(line)
        }
    }
}

/// A field that only a picker can fill.
struct ReceiptValue: View {
    var label: String
    var text: String

    var body: some View {
        Text(text)
            .ionicFont(17)
            .foregroundStyle(.black)
            .lineLimit(1)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: Metrics.fieldHeight)
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityValue(text)
            .accessibilityIdentifier(label)
    }
}

/// The note, 80 points high and scrolling beyond that.
struct ReceiptNoteField: View {
    @Binding var text: String

    var body: some View {
        FormField(label: "Note (optional)") {
            TextEditor(text: $text)
                .ionicFont(17)
                .foregroundStyle(.black)
                .textInputAutocapitalization(.never)
                .scrollContentBackground(.hidden)
                // The text view adds five points of its own.
                .padding(.horizontal, 3)
                .frame(height: 80)
                .padding(.top, -4)
                .accessibilityLabel("Note (optional)")
                .accessibilityIdentifier("Note (optional)")
        }
    }
}

/// The dark label button with the chosen labels beside it.
struct ReceiptLabels: View {
    var text: String
    var onPick: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(spacing: 4) {
                Button(action: onPick) { Image(.tagsSmall) }
                    .buttonStyle(GradientButtonStyle(gradient: .dark, height: 50, glows: false))
                    .padding(.horizontal, 2)
                    .padding(.top, 4)
                    .accessibilityLabel("Add Labels (optional)")
                    .accessibilityIdentifier("receipt-labels")
                Text("Add Labels (optional)")
                    .ionicFont(12)
                    .foregroundStyle(Palette.uploadText)
                    .multilineTextAlignment(.center)
                    .lineSpacing(0.67)
                    .frame(height: 30)
                    .accessibilityHidden(true)
            }
            .frame(width: 77.5)
            Text(text)
                .ionicFont(17)
                .foregroundStyle(.black)
                .padding(.vertical, 10)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 80, alignment: .topLeading)
                .padding(.top, 6)
                .accessibilityIdentifier("receipt-label-names")
        }
    }
}
