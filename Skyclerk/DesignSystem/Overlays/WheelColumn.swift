//
// WheelColumn.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One spinning column of the date picker.
struct WheelColumn: View {
    var name: String
    var options: [String]
    @Binding var selection: Int
    /// How far the column sits from the middle of the screen, before perspective. Rows turning away drift back towards it.
    var axisOffset: CGFloat = 0

    /// How far the wheel is dragged from the selected row, in points.
    @State private var drag: CGFloat = 0

    fileprivate static let rowHeight: CGFloat = 46

    var body: some View {
        WheelRows(options: options, axisOffset: axisOffset, position: CGFloat(selection) * Self.rowHeight - drag)
            .contentShape(Rectangle())
            .gesture(spin)
            .sensoryFeedback(.selection, trigger: selection)
            .accessibilityElement()
            .accessibilityLabel(name)
            .accessibilityValue(options[min(selection, options.count - 1)])
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: selection = min(selection + 1, options.count - 1)
                case .decrement: selection = max(selection - 1, 0)
                @unknown default: break
                }
            }
    }

    /// Follows the finger, then coasts to the row the flick would reach.
    private var spin: some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in drag = resisted(value.translation.height) }
            .onEnded { value in
                let target = CGFloat(selection) - value.predictedEndTranslation.height / Self.rowHeight
                let row = min(max(Int(target.rounded()), 0), options.count - 1)
                let distance = abs(row - selection)
                withAnimation(.easeOut(duration: min(0.2 + Double(distance) * 0.06, 1.2))) {
                    selection = row
                    drag = 0
                }
            }
    }

    /// Lets the wheel be pulled a little past its ends.
    private func resisted(_ translation: CGFloat) -> CGFloat {
        let highest = CGFloat(selection) * Self.rowHeight
        let lowest = highest - CGFloat(options.count - 1) * Self.rowHeight
        if translation > highest { return highest + pow(translation - highest, 0.8) }
        if translation < lowest { return lowest - pow(lowest - translation, 0.8) }
        return translation
    }
}

/// Draws the rows on a drum. Animatable, so rows travel around it instead of moving in straight lines.
private struct WheelRows: View, Animatable {
    var options: [String]
    var axisOffset: CGFloat
    nonisolated var position: CGFloat

    nonisolated var animatableData: CGFloat {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        let nearest = Int((position / WheelColumn.rowHeight).rounded())
        ZStack {
            ForEach(max(0, nearest - 4)..<max(max(0, nearest - 4), min(options.count, nearest + 5)), id: \.self) { index in
                row(index)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .clipped()
    }

    /// Places one row with Ionic's numbers: 0.46 degrees per point on a drum of radius 90 seen from 1000 points away.
    @ViewBuilder private func row(_ index: Int) -> some View {
        let degrees = 0.46 * (CGFloat(index) * WheelColumn.rowHeight - position)
        if abs(degrees) < 90 {
            let angle = degrees * .pi / 180
            let scale = 1000 / (1000 - 90 * cos(angle))
            Text(options[index])
                .font(.system(size: 20))
                .foregroundStyle(.black)
                .fixedSize()
                .frame(height: 42)
                .padding(.bottom, 4)
                .scaleEffect(x: scale, y: scale * cos(angle))
                .offset(x: axisOffset * (scale - 1000 / 910), y: 102.8 - WheelColumn.rowHeight / 2 + 90 * sin(angle) * scale)
        }
    }
}
