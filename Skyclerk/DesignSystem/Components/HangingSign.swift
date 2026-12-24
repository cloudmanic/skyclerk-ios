//
// HangingSign.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The shop sign: a sun yellow board with a double border, hung from a nail and a little crooked.
/// It carries one big word or figure between two small lines.
struct HangingSign: View {
    /// What the sign says about the figure on it.
    enum Tone: Sendable {
        case normal
        /// The big line turns red, for a loss.
        case loss
    }

    var top: String
    var big: String
    var bottom: String
    var tone: Tone
    /// The board's width. The height and the lettering follow it.
    var width: CGFloat

    @Environment(\.colorScheme) private var colorScheme

    private static let tilt = Angle.degrees(-1.8)

    /// Creates a sign.
    init(top: String, big: String, bottom: String, tone: Tone = .normal, width: CGFloat = 304) {
        self.top = top
        self.big = big
        self.bottom = bottom
        self.tone = tone
        self.width = width
    }

    private var scale: CGFloat { width / 304 }
    private var height: CGFloat { 146 * scale }
    private var rope: CGFloat { 32 * scale }

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: rope)
            board
        }
        .frame(width: width)
        .background(alignment: .top) { ropes }
        .padding(.bottom, 5 * scale)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(top) \(big). \(bottom)")
    }

    /// The board with its two borders and three lines.
    private var board: some View {
        let shape = RoundedRectangle(cornerRadius: 18 * scale)
        return VStack(spacing: 1 * scale) {
            Text(top).type(Typography.signLine.sized(12 * scale))
            Text(big)
                .type(Typography.sign.sized(62 * scale))
                .foregroundStyle(tone == .loss ? Theme.danger : Theme.onSun)
                .minimumScaleFactor(0.3)
                .frame(height: 66 * scale)
            Text(bottom).type(Typography.signLine.sized(12 * scale))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .foregroundStyle(Theme.onSun)
        .padding(.horizontal, 18 * scale)
        .frame(width: width, height: height)
        .background(Theme.sun, in: shape)
        .overlay { shape.strokeBorder(Theme.keyLine, lineWidth: 2.5 * scale) }
        .overlay { RoundedRectangle(cornerRadius: 11 * scale).strokeBorder(Theme.onSun, lineWidth: 1.5 * scale).padding(6 * scale) }
        .background { shape.fill(Theme.keyLine).offset(y: 5 * scale) }
        // After dark the sign is the one thing still lit.
        .shadow(color: colorScheme == .dark ? Theme.sun.opacity(0.28) : .clear, radius: 23 * scale)
        .rotationEffect(Self.tilt)
    }

    /// The nail and the two lines down to the board, which end where the tilted board's top edge is.
    private var ropes: some View {
        Canvas { context, size in
            let nail = CGPoint(x: size.width / 2, y: 4 * scale)
            let center = CGPoint(x: size.width / 2, y: rope + height / 2)
            let color = colorScheme == .dark ? Color(hex: 0x898989) : Theme.ink
            for side in [-1.0, 1.0] {
                let hook = Self.rotate(CGPoint(x: center.x + side * width * 0.27, y: rope + 2 * scale), around: center, by: Self.tilt)
                var line = Path()
                line.move(to: nail)
                line.addLine(to: hook)
                context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 2 * scale, lineCap: .round))
            }
            let dot = CGRect(x: nail.x - 5 * scale, y: nail.y - 4 * scale + 1, width: 10 * scale, height: 10 * scale)
            context.fill(Path(ellipseIn: dot), with: .color(color))
        }
        .frame(height: rope + height)
        .accessibilityHidden(true)
    }

    /// Turns a point around another, the way the board is turned.
    private static func rotate(_ point: CGPoint, around center: CGPoint, by angle: Angle) -> CGPoint {
        let (dx, dy) = (point.x - center.x, point.y - center.y)
        let (sine, cosine) = (CGFloat(sin(angle.radians)), CGFloat(cos(angle.radians)))
        return CGPoint(x: center.x + dx * cosine - dy * sine, y: center.y + dx * sine + dy * cosine)
    }
}
