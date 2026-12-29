//
// Pen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The outline of one highlighter pass: nearly parallel edges and chisel-cut ends where a second pass shows.
/// It fills the frame it is given.
struct Swipe: Shape {
    /// Draws the pass. The ends are sized from the nib, so a long swipe and a short one are cut by the same pen.
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height, a = h * 0.14
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x, y: rect.minY + y * h) }
        var path = Path()
        path.move(to: p(a * 1.2, 0.14))
        path.addCurve(to: p(w * 0.72, 0.07), control1: p(w * 0.25, 0.05), control2: p(w * 0.5, 0.13))
        path.addCurve(to: p(w - a * 0.6, 0.05), control1: p(w * 0.94, 0.01), control2: p(w - a * 3, 0.02))
        path.addLine(to: p(w, 0.30))
        path.addLine(to: p(w - a * 0.9, 0.35))
        path.addLine(to: p(w - a * 0.3, 0.63))
        path.addCurve(to: p(w - a * 1.3, 0.95), control1: p(w - a * 0.5, 0.80), control2: p(w - a * 0.9, 0.90))
        path.addCurve(to: p(w * 0.34, 0.96), control1: p(w * 0.76, 1), control2: p(w * 0.55, 0.90))
        path.addCurve(to: p(a * 0.5, 1), control1: p(w * 0.13, 1.02), control2: p(a * 3, 0.97))
        path.addLine(to: p(0, 0.72))
        path.addLine(to: p(a * 0.8, 0.66))
        path.closeSubpath()
        return path
    }
}

extension View {
    /// Puts a highlighter swipe behind the view, a little wider than it and slightly turned.
    /// `isOn` lets a row of choices mark only the chosen one without changing its size.
    func marked(_ color: Color = Theme.sun, isOn: Bool = true, turn: Double = -1.2, outset: CGFloat = 8) -> some View {
        background {
            if isOn {
                Swipe().fill(color).padding(.horizontal, -outset).padding(.vertical, -1).rotationEffect(.degrees(turn))
                    .transition(.scale(scale: 0.4, anchor: .leading).combined(with: .opacity))
                    .accessibilityHidden(true)
            }
        }
    }
}

/// One pass of the pen. A mark is several of these, each pressed a little differently, the way a real nib writes.
private struct PenStroke: Shape {
    var draw: @Sendable (CGRect) -> Path

    /// Draws the pass in the frame it is given.
    func path(in rect: CGRect) -> Path { draw(rect) }
}

/// Pen strokes drawn on top of each other in the colour that reads on the surface below.
private struct PenStrokes: View {
    var strokes: [(width: CGFloat, draw: @Sendable (CGRect) -> Path)]
    var color: Color?

    @Environment(\.surface) private var surface

    var body: some View {
        ZStack {
            ForEach(Array(strokes.enumerated()), id: \.offset) { _, stroke in
                PenStroke(draw: stroke.draw)
                    .stroke(color ?? surface.pen, style: StrokeStyle(lineWidth: stroke.width, lineCap: .round, lineJoin: .round))
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// A point in a mark that was drawn in a box of `box` size, moved into the frame the mark gets.
private func scaled(_ x: CGFloat, _ y: CGFloat, from box: CGSize, to rect: CGRect) -> CGPoint {
    CGPoint(x: rect.minX + x / box.width * rect.width, y: rect.minY + y / box.height * rect.height)
}

/// A pen circle around the chosen thing. It is drawn anticlockwise from the top, presses hardest on the way down
/// and lifts off at the end, so the ends overlap without meeting. It fills its frame.
struct PenLoop: View {
    /// How hard the pen presses; 1 suits a loop around a word.
    var weight: CGFloat = 1
    var color: Color?

    var body: some View {
        PenStrokes(strokes: [
            (2.1 * weight, { r in Self.arc(r, from: (0.66, 0.07), (0.30, -0.03), (-0.01, 0.22), to: (0.03, 0.54)) }),
            (2.8 * weight, { r in Self.arc(r, from: (0.03, 0.54), (0.07, 0.86), (0.36, 1.02), to: (0.64, 0.96)) }),
            (2.4 * weight, { r in Self.arc(r, from: (0.64, 0.96), (0.92, 0.90), (1.03, 0.62), to: (0.97, 0.37)) }),
            (1.8 * weight, { r in Self.arc(r, from: (0.97, 0.37), (0.92, 0.13), (0.64, 0), to: (0.36, 0.10)) }),
        ], color: color)
    }

    /// One quarter of the loop, with its points given as shares of the frame.
    private static func arc(_ rect: CGRect, from start: (CGFloat, CGFloat), _ c1: (CGFloat, CGFloat), _ c2: (CGFloat, CGFloat),
                            to end: (CGFloat, CGFloat)) -> Path {
        let unit = CGSize(width: 1, height: 1)
        var path = Path()
        path.move(to: scaled(start.0, start.1, from: unit, to: rect))
        path.addCurve(to: scaled(end.0, end.1, from: unit, to: rect), control1: scaled(c1.0, c1.1, from: unit, to: rect),
                      control2: scaled(c2.0, c2.1, from: unit, to: rect))
        return path
    }
}

extension View {
    /// Draws a pen loop around the view when `isOn`, a little larger than the view itself.
    func looped(_ isOn: Bool = true, weight: CGFloat = 0.85, color: Color? = nil, outset: CGFloat = 0) -> some View {
        overlay {
            if isOn {
                PenLoop(weight: weight, color: color).padding(-outset).transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
    }
}

/// A curved pen arrow: one stroke for the shaft and two lighter flicks for the head.
/// Its three points are shares of the frame: where it starts, where the curve leans to, and where it points.
struct PenArrow: View {
    var from: UnitPoint
    var bend: UnitPoint
    var to: UnitPoint
    var weight: CGFloat = 1
    var color: Color?

    var body: some View {
        let from = from, bend = bend, to = to
        PenStrokes(strokes: [
            (2.4 * weight, { r in
                var path = Path()
                path.move(to: Self.point(from, in: r))
                path.addQuadCurve(to: Self.point(to, in: r), control: Self.point(bend, in: r))
                return path
            }),
            (1.9 * weight, { r in
                let tip = Self.point(to, in: r), lean = Self.point(bend, in: r)
                let angle = atan2(tip.y - lean.y, tip.x - lean.x), head: CGFloat = 8
                var path = Path()
                path.move(to: CGPoint(x: tip.x + head * cos(angle + 2.653), y: tip.y + head * sin(angle + 2.653)))
                path.addLine(to: tip)
                path.addLine(to: CGPoint(x: tip.x + head * 1.05 * cos(angle - 2.618), y: tip.y + head * 1.05 * sin(angle - 2.618)))
                return path
            }),
        ], color: color)
    }

    /// A share of the frame as a point in it.
    private static func point(_ unit: UnitPoint, in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + unit.x * rect.width, y: rect.minY + unit.y * rect.height)
    }
}

/// A quick double underline: a firm stroke out and a lighter one back. It is as wide as its frame and 12 points high.
struct PenUnderline: View {
    var color: Color?

    var body: some View {
        PenStrokes(strokes: [
            (2.5, { r in
                var path = Path()
                path.move(to: CGPoint(x: r.minX + 1, y: r.minY + 4))
                path.addCurve(to: CGPoint(x: r.maxX - 1, y: r.minY + 2.5), control1: CGPoint(x: r.minX + 0.25 * r.width, y: r.minY + 1.5),
                              control2: CGPoint(x: r.minX + 0.6 * r.width, y: r.minY + 6))
                return path
            }),
            (1.8, { r in
                var path = Path()
                path.move(to: CGPoint(x: r.minX + 0.10 * r.width, y: r.minY + 8))
                path.addCurve(to: CGPoint(x: r.minX + 0.93 * r.width, y: r.minY + 6.5),
                              control1: CGPoint(x: r.minX + 0.4 * r.width, y: r.minY + 6),
                              control2: CGPoint(x: r.minX + 0.7 * r.width, y: r.minY + 9.5))
                return path
            }),
        ], color: color)
        .frame(height: 12)
    }
}

/// A small mark made with two or three strokes of the pen.
struct PenSign: View {
    /// Which mark to draw.
    enum Kind: Sendable {
        /// Done and fine.
        case tick
        /// Did not work.
        case cross
        /// Still being worked on: an open circle.
        case wait
        /// Three tally strokes, for a count.
        case tally
    }

    var kind: Kind
    var color: Color?
    /// The side of the square the mark is drawn in.
    var size: CGFloat = 22

    /// Creates a mark.
    init(_ kind: Kind, color: Color? = nil, size: CGFloat = 22) {
        self.kind = kind
        self.color = color
        self.size = size
    }

    var body: some View {
        PenStrokes(strokes: strokes, color: color).frame(width: size, height: size)
    }

    /// The strokes of each mark, drawn in the box they were designed in and scaled to the frame.
    private var strokes: [(width: CGFloat, draw: @Sendable (CGRect) -> Path)] {
        switch kind {
        case .tick:
            let box = CGSize(width: 22, height: 18)
            return [
                (2.9, { r in Path { $0.move(to: scaled(2, 10, from: box, to: r)); $0.addLine(to: scaled(7, 16, from: box, to: r)) } }),
                (2.2, { r in
                    Path {
                        $0.move(to: scaled(7, 16, from: box, to: r))
                        $0.addCurve(to: scaled(20, 1, from: box, to: r), control1: scaled(9, 9, from: box, to: r),
                                    control2: scaled(14, 4, from: box, to: r))
                    }
                }),
            ]
        case .cross:
            let box = CGSize(width: 20, height: 20)
            return [
                (2.7, { r in
                    Path {
                        $0.move(to: scaled(3, 3, from: box, to: r))
                        $0.addCurve(to: scaled(17, 17, from: box, to: r), control1: scaled(7, 7, from: box, to: r),
                                    control2: scaled(12, 12, from: box, to: r))
                    }
                }),
                (2.1, { r in
                    Path {
                        $0.move(to: scaled(17, 2, from: box, to: r))
                        $0.addCurve(to: scaled(2, 18, from: box, to: r), control1: scaled(12, 8, from: box, to: r),
                                    control2: scaled(7, 13, from: box, to: r))
                    }
                }),
            ]
        case .wait:
            let box = CGSize(width: 26, height: 28)
            return [
                (2.2, { r in
                    Path {
                        $0.move(to: scaled(17, 3, from: box, to: r))
                        $0.addCurve(to: scaled(3, 15, from: box, to: r), control1: scaled(9, 1, from: box, to: r),
                                    control2: scaled(2, 7, from: box, to: r))
                    }
                }),
                (2.7, { r in
                    Path {
                        $0.move(to: scaled(3, 15, from: box, to: r))
                        $0.addCurve(to: scaled(19, 21, from: box, to: r), control1: scaled(4, 23, from: box, to: r),
                                    control2: scaled(13, 26, from: box, to: r))
                        $0.addCurve(to: scaled(21, 8, from: box, to: r), control1: scaled(23, 18, from: box, to: r),
                                    control2: scaled(24, 12, from: box, to: r))
                    }
                }),
            ]
        case .tally:
            let box = CGSize(width: 30, height: 30)
            return [
                (2.8, { r in Path { $0.move(to: scaled(4, 3, from: box, to: r)); $0.addLine(to: scaled(6, 27, from: box, to: r)) } }),
                (2.4, { r in Path { $0.move(to: scaled(14, 2, from: box, to: r)); $0.addLine(to: scaled(15, 27, from: box, to: r)) } }),
                (2.6, { r in Path { $0.move(to: scaled(23, 4, from: box, to: r)); $0.addLine(to: scaled(25, 28, from: box, to: r)) } }),
            ]
        }
    }
}

/// The hand-drawn dot that means Add everywhere: not quite a circle, turned a little.
struct Blob: Shape {
    /// Draws the dot in the frame it is given.
    func path(in rect: CGRect) -> Path {
        let box = CGSize(width: 64, height: 64)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { scaled(x, y, from: box, to: rect) }
        var path = Path()
        path.move(to: p(32, 2))
        path.addCurve(to: p(62, 31), control1: p(48, 0), control2: p(62, 13))
        path.addCurve(to: p(32, 62), control1: p(63, 49), control2: p(50, 62))
        path.addCurve(to: p(2, 32), control1: p(15, 63), control2: p(1, 50))
        path.addCurve(to: p(32, 2), control1: p(2, 15), control2: p(14, 3))
        path.closeSubpath()
        return path.applying(CGAffineTransform(translationX: -rect.midX, y: -rect.midY)
            .concatenating(CGAffineTransform(rotationAngle: -8 * .pi / 180))
            .concatenating(CGAffineTransform(translationX: rect.midX, y: rect.midY)))
    }
}

/// The yellow Add dot with its plus.
struct AddDot: View {
    /// The dot's width and height.
    var size: CGFloat = 60
    /// The colour of the ring that lifts the dot off what is behind it. Nil draws no ring.
    var ring: Color?

    var body: some View {
        Blob()
            .fill(Theme.sun)
            .overlay { if let ring { Blob().stroke(ring, lineWidth: size * 0.085) } }
            .overlay {
                Image(systemName: "plus").font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(Theme.onSun)
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// A few words written in pen, turned a little. Use it for one remark a screen makes about its numbers.
struct HandNote: View {
    var text: String
    var style: TypeStyle
    var turn: Double
    var color: Color?

    @Environment(\.surface) private var surface

    /// Creates a note.
    init(_ text: String, style: TypeStyle = Typography.hand, turn: Double = -4, color: Color? = nil) {
        self.text = text
        self.style = style
        self.turn = turn
        self.color = color
    }

    var body: some View {
        // The last letter leans past its own width, and the hard space keeps it from being cut off.
        Text(text + "\u{00A0}")
            .type(style)
            .lineSpacing(-4)
            .accessibilityLabel(text)
            .foregroundStyle(color ?? surface.pen)
            .fixedSize(horizontal: false, vertical: true)
            .rotationEffect(.degrees(turn))
    }
}
