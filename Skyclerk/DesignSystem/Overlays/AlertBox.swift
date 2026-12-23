//
// AlertBox.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Ionic's iOS alert, version 4.2, measure for measure.
struct AlertBox: View {
    @Bindable var model: AlertModel

    private static let line = Color.black.opacity(0.2)

    var body: some View {
        ClampedWidth(range: 250...270) {
            VStack(spacing: 0) {
                Text(model.title)
                    .ionicFont(17, .semibold)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 20.4)
                    // A third of a point short of Ionic's 20 and 7, which is how browsers round them.
                    .padding(.top, 19.67)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6.67)
                    .accessibilityAddTraits(.isHeader)
                messageText
                content
                AlertButtonRow {
                    ForEach(model.buttons.indices, id: \.self) { index in
                        button(index)
                    }
                }
            }
        }
        .foregroundStyle(.black)
        .background(Color(hex: 0xF9F9F9))
        .clipShape(.rect(cornerRadius: 13, style: .circular))
        // Browsers round a box with a scrolling or an empty list up to the next pixel.
        .offset(y: isPixelHigher ? -0.34 : 0)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("alert")
    }

    /// Whether the box holds a list that scrolls or has no rows.
    private var isPixelHigher: Bool {
        guard model.content == .radio || model.content == .checkboxes else { return false }
        return model.options.isEmpty || model.options.count > 5
    }

    @ViewBuilder private var messageText: some View {
        if let message = model.message, !message.isEmpty {
            CappedScroll(maxHeight: 240) {
                Text(message)
                    .ionicFont(13)
                    // CSS lines are 16 points high here, half a point more than the system's.
                    .lineSpacing(0.5)
                    .multilineTextAlignment(.center)
                    .offset(y: 0.67)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 21.5)
            }
        } else {
            Color.clear.frame(height: 12)
        }
    }

    @ViewBuilder private var content: some View {
        switch model.content {
        case .none:
            EmptyView()
        case .fields:
            VStack(spacing: 10) {
                ForEach(model.fields.indices, id: \.self) { AlertInput(field: $model.fields[$0]) }
            }
            .padding(.top, 10)
            .padding(.horizontal, 16)
            .padding(.bottom, 21)
        case .radio where model.options.isEmpty, .checkboxes where model.options.isEmpty:
            EmptyView()
        case .radio, .checkboxes:
            Self.line.frame(height: Metrics.hairline)
            CappedScroll(maxHeight: 239.34) {
                LazyVStack(spacing: 0) {
                    ForEach(model.options.indices, id: \.self) { option($0) }
                }
            }
        }
    }

    /// One 44-point row of a list.
    private func option(_ index: Int) -> some View {
        let isOn = model.selected.contains(index)
        let isRadio = model.content == .radio
        return Button {
            if isRadio {
                model.selected = [index]
            } else {
                model.selected.formSymmetricDifference([index])
            }
        } label: {
            HStack(spacing: 0) {
                if !isRadio { CheckCircle(isOn: isOn).padding(.leading, 16).padding(.trailing, 6) }
                Text(model.options[index])
                    .ionicFont(14)
                    .foregroundStyle(isRadio && isOn ? Palette.primary : .black)
                    .lineLimit(1)
                    .offset(y: 1)
                    .padding(.horizontal, 13)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if isRadio {
                    Tick(size: CGSize(width: 6, height: 12), thickness: 2)
                        .fill(Palette.primary)
                        .frame(width: 30, height: 14)
                        .offset(x: -5, y: -1)
                        .opacity(isOn ? 1 : 0)
                }
            }
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// One button. The last is bold, and lines separate them.
    private func button(_ index: Int) -> some View {
        Button { model.close(index) } label: {
            Text(model.buttons[index])
                .ionicFont(17, index == model.buttons.count - 1 ? .bold : .regular)
                .foregroundStyle(Palette.primary)
                .lineLimit(1)
                .offset(y: 0.9)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .overlay(alignment: .top) { Self.line.frame(height: Metrics.hairline) }
                .overlay(alignment: .trailing) {
                    if index < model.buttons.count - 1 { Self.line.frame(width: Metrics.hairline) }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The small bordered field in an alert.
private struct AlertInput: View {
    @Binding var field: AlertField

    var body: some View {
        Group {
            if field.style == .password {
                SecureField("", text: $field.text, prompt: prompt)
            } else {
                TextField("", text: $field.text, prompt: prompt)
                    .keyboardType(field.style == .email ? .emailAddress : .default)
                    .textInputAutocapitalization(field.style == .email ? .never : .sentences)
                    .autocorrectionDisabled(field.style == .email)
            }
        }
        .ionicFont(13)
        .foregroundStyle(.black)
        .padding(.horizontal, 7)
        .frame(height: 30)
        .background(.white)
        .clipShape(.rect(cornerRadius: 4, style: .circular))
        .overlay { RoundedRectangle(cornerRadius: 4, style: .circular).strokeBorder(Color(hex: 0xBFBFBF), lineWidth: 1) }
        .focusesFromWholeBox()
        .accessibilityLabel(field.placeholder)
    }

    private var prompt: Text { Text(field.placeholder).foregroundStyle(Color(hex: 0x999999)) }
}

/// The round checkbox in a list.
private struct CheckCircle: View {
    var isOn: Bool

    var body: some View {
        Circle()
            .fill(isOn ? Palette.primary : .white)
            .overlay { Circle().strokeBorder(isOn ? Palette.primary : Palette.hairline, lineWidth: 1) }
            .overlay { Tick(size: CGSize(width: 5, height: 12), thickness: 1).fill(.white).offset(x: 0.5, y: -1).opacity(isOn ? 1 : 0) }
            .frame(width: 24, height: 24)
    }
}

/// A check mark made the CSS way: the right and bottom borders of a box turned by 45 degrees.
private struct Tick: Shape {
    var size: CGSize
    var thickness: CGFloat

    /// Draws the two borders around the center of the space.
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(CGRect(x: size.width / 2 - thickness, y: -size.height / 2, width: thickness, height: size.height))
        path.addRect(CGRect(x: -size.width / 2, y: size.height / 2 - thickness, width: size.width, height: thickness))
        return path.applying(CGAffineTransform(translationX: rect.midX, y: rect.midY).rotated(by: .pi / 4))
    }
}
