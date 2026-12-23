//
// SettingsRows.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// A caption in capitals above a white card of rows.
struct SettingsSection<Rows: View>: View {
    var title: String
    @ViewBuilder var rows: Rows

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text(title.uppercased())
                .ionicFont(16)
                .foregroundStyle(.black)
                .frame(height: 18)
                .offset(y: 1 / 3)
                .padding(.leading, 20)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { rows }
                .frame(maxWidth: .infinity)
                .clipShape(.rect(cornerRadius: 8, style: .circular))
                .background {
                    RoundedRectangle(cornerRadius: 8, style: .circular)
                        .fill(.white)
                        .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
                }
                .padding(.horizontal, 16)
        }
    }
}

/// One tappable row with an arrow and a line below it.
struct SettingsRow: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                Text(title).ionicFont(17).foregroundStyle(.black).lineLimit(1).offset(y: -1 / 3)
                Spacer(minLength: 8)
                DetailArrow().fill(.black.opacity(0.25)).frame(width: 20, height: 20)
            }
            .padding(.leading, 36)
            .padding(.trailing, 8)
            .frame(height: 44)
            .padding(.bottom, 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(SettingsRowStyle())
        .accessibilityIdentifier(title)
    }
}

/// Turns a row gray while pressed, with the separator on top.
private struct SettingsRowStyle: ButtonStyle {
    /// Draws the row around its label.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Color(hex: 0xD9D9D9) : .white)
            .overlay(alignment: .bottom) { Palette.hairline.frame(height: Metrics.hairline) }
    }
}

/// The app's version, which is only for reading.
struct SettingsVersionRow: View {
    var body: some View {
        HStack(spacing: 0) {
            Text("Version").foregroundStyle(.black)
            Spacer(minLength: 8)
            Text(AppConfig.version).foregroundStyle(Palette.noteText)
        }
        .ionicFont(17)
        .offset(y: -1 / 3)
        .padding(.leading, 36)
        .padding(.trailing, 16)
        .frame(height: 44)
        .background(.white)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("Version")
    }
}

/// Ionicons' "ios-arrow-forward", drawn in its own 512-point grid.
private struct DetailArrow: Shape {
    /// Traces the icon and scales it to the space.
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 294.1, y: 256))
        path.addLine(to: CGPoint(x: 167, y: 129))
        path.addCurve(to: CGPoint(x: 167, y: 95), control1: CGPoint(x: 157.6, y: 119.6), control2: CGPoint(x: 157.6, y: 104.4))
        path.addCurve(to: CGPoint(x: 201, y: 95), control1: CGPoint(x: 176.4, y: 85.6), control2: CGPoint(x: 191.6, y: 85.7))
        path.addLine(to: CGPoint(x: 345, y: 238.9))
        path.addCurve(to: CGPoint(x: 345.7, y: 272), control1: CGPoint(x: 354.1, y: 248), control2: CGPoint(x: 354.3, y: 262.6))
        path.addLine(to: CGPoint(x: 201.1, y: 417))
        path.addCurve(to: CGPoint(x: 167.1, y: 417), control1: CGPoint(x: 191.7, y: 426.4), control2: CGPoint(x: 176.5, y: 426.4))
        path.addCurve(to: CGPoint(x: 167.1, y: 383), control1: CGPoint(x: 157.7, y: 407.6), control2: CGPoint(x: 157.7, y: 392.4))
        path.closeSubpath()
        return path.applying(CGAffineTransform(scaleX: rect.width / 512, y: rect.height / 512))
    }
}
