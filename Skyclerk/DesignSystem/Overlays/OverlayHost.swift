//
// OverlayHost.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Draws what OverlayCenter holds. There is one, above the whole app.
struct OverlayHost: View {
    var center: OverlayCenter

    /// Ionic's 0.3, corrected for iOS rounding white down to #B2 where browsers show #B3.
    private static let dialogDim = 0.298

    var body: some View {
        ZStack {
            ForEach(center.items) { item in
                switch item.layer {
                case let .alert(model):
                    backdrop(Self.dialogDim) { model.close(nil) }
                    AlertBox(model: model).centeredOnScreen().transition(.ionicDialog)
                case let .loading(text):
                    backdrop(Self.dialogDim) {}
                    LoadingBox(text: text).centeredOnScreen().transition(.ionicDialog)
                case let .datePicker(model):
                    backdrop(0.26) { model.close(nil) }
                    DateWheelSheet(model: model).transition(.move(edge: .bottom))
                }
            }
            VStack {
                if let toast = center.toast {
                    ToastBox(text: toast.text)
                        .id(toast.id)
                        .transition(.offset(y: -160))
                }
                Spacer()
            }
        }
    }

    /// The dimmed layer that catches taps outside.
    private func backdrop(_ opacity: Double, onTap: @escaping () -> Void) -> some View {
        Color.black.opacity(opacity)
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
            .transition(.opacity)
            .accessibilityHidden(true)
    }
}

private extension View {
    /// Centers on the whole screen, or on what the keyboard leaves of it. The status bar and home indicator
    /// are not equally high, so centering between them would sit too low.
    func centeredOnScreen() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity).ignoresSafeArea(.container)
    }
}

private extension AnyTransition {
    /// Ionic's dialogs shrink into place and keep shrinking as they leave.
    static var ionicDialog: AnyTransition {
        .asymmetric(insertion: .opacity.combined(with: .scale(scale: 1.1)), removal: .opacity.combined(with: .scale(scale: 0.9)))
    }
}

/// The rounded message bar at the top of the screen.
private struct ToastBox: View {
    var text: String

    var body: some View {
        Text(text)
            .ionicFont(14)
            .foregroundStyle(Color(hex: 0x262626))
            .offset(y: 0.67)
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: 0xF2F2F2), in: .rect(cornerRadius: 14, style: .circular))
            .padding(10)
            .allowsHitTesting(false)
            .accessibilityIdentifier("toast")
    }
}

/// The box with a spinner and a text.
private struct LoadingBox: View {
    var text: String

    var body: some View {
        HStack(spacing: 16) {
            BubbleSpinner().offset(y: -1.5)
            Text(text).ionicFont(14, .bold).foregroundStyle(.black).offset(y: 1)
        }
        .padding(.horizontal, 34)
        .frame(height: 79)
        .background(Color(hex: 0xF2F2F2), in: .rect(cornerRadius: 8, style: .circular))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("loading")
    }
}

/// Ionic's "bubbles" spinner: nine dots in a ring that shrink one after the other.
struct BubbleSpinner: View {
    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let now = timeline.date.timeIntervalSinceReferenceDate
                for index in 0..<9 {
                    let share = Double(index) / 9
                    let radius = 2.2 * (1 - (now - share + 1).truncatingRemainder(dividingBy: 1))
                    let angle = 2 * Double.pi * share
                    let center = CGPoint(x: size.width / 2 + 9 * cos(angle), y: size.height / 2 + 9 * sin(angle))
                    let dot = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: dot), with: .color(Color(hex: 0x666666)))
                }
            }
        }
        .frame(width: 28, height: 28)
        .accessibilityHidden(true)
    }
}
