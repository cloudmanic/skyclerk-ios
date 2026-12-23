//
// FormComponents.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The dark rounded card forms sit in.
struct FormCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .padding(Metrics.cardPadding)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .circular)
                    .fill(Palette.formCard)
                    .shadow(color: .black.opacity(0.75), radius: 8)
            }
    }
}

/// The big centered title at the top of a card.
struct FormTitle: View {
    var text: Text
    var size: CGFloat = 35
    var color: Color
    var icon: ImageResource?

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            if let icon { Image(icon).offset(y: -2 / 3) }
            text.ionicFont(size, .bold)
        }
        .foregroundStyle(color)
        .multilineTextAlignment(.center)
        .padding(.top, 10 + 2 / 3)
        .padding(.bottom, 4 + 1 / 3)
        .frame(maxWidth: .infinity)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A caption above a field, spaced so a caption plus a text field is 78 points high.
struct FormField<Field: View>: View {
    var label: String
    @ViewBuilder var field: Field

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .ionicFont(16, .semibold)
                .foregroundStyle(Palette.formLabel)
                .lineLimit(1)
                .frame(height: 18)
                .padding(.top, 10 + 1 / 3)
                .padding(.bottom, 13 + 2 / 3)
                .accessibilityHidden(true)
            field
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A white one-line field. Pass keyboard and content type with the usual modifiers.
struct FormTextField: View {
    var label: String
    @Binding var text: String
    var placeholder = ""
    var isSecure = false

    var body: some View {
        Group {
            if isSecure {
                SecureField("", text: $text, prompt: prompt)
            } else {
                TextField("", text: $text, prompt: prompt)
            }
        }
        .ionicFont(17)
        .foregroundStyle(.black)
        .padding(.horizontal, 8)
        .padding(.bottom, 2 / 3)
        .frame(height: Metrics.fieldHeight)
        .background(.white, in: .rect(cornerRadius: Metrics.fieldRadius, style: .circular))
        .focusesFromWholeBox()
        .accessibilityLabel(label)
        .accessibilityIdentifier(label)
    }

    /// The hybrid shows placeholders as half-transparent black.
    private var prompt: Text { Text(placeholder).foregroundStyle(.black.opacity(0.5)) }
}

/// Starts editing on a tap anywhere in a field's box. The system's field is only as high as its text.
private struct WholeBoxFocus: ViewModifier {
    @FocusState private var isFocused: Bool

    /// Catches the taps that miss the text itself.
    func body(content: Content) -> some View {
        content
            .focused($isFocused)
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
    }
}

extension View {
    /// Makes a text field react to taps on its padding. Apply it after the padding and the frame.
    func focusesFromWholeBox() -> some View { modifier(WholeBoxFocus()) }
}

/// A field with the gray picker button beside it, 78 points high plus 20 below.
struct PickerField<Field: View>: View {
    var label: String
    var buttonLabel: String
    var action: () -> Void
    @ViewBuilder var field: Field

    var body: some View {
        FormField(label: label) { field }
            .padding(.trailing, 60)
            .overlay(alignment: .bottomTrailing) {
                GrayIconButton(image: .doubleChevronDown, label: buttonLabel, action: action).padding(.bottom, 1)
            }
            .padding(.bottom, 20)
    }
}

/// The white box that shows a date and opens the wheel picker when tapped.
struct DateField: View {
    var label: String
    var date: Date
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(DateText.field(date))
                .ionicFont(17)
                .foregroundStyle(.black)
                // The hybrid lines the date up with the shorter amount field beside it.
                .offset(y: -1.4)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: Metrics.dateFieldHeight)
                .background(.white, in: .rect(cornerRadius: Metrics.fieldRadius, style: .circular))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(DateText.field(date))
        .accessibilityIdentifier(label)
    }
}
