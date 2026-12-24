//
// Motion.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI
import UIKit

/// How things move: quick and physical. Every animation goes through `Motion.animate` or `.motion`, which
/// drop the movement when Reduce Motion is on.
enum Motion {
    /// A button giving way and coming back.
    static let press = Animation.snappy(duration: 0.12, extraBounce: 0)
    /// A pen mark landing on paper.
    static let mark = Animation.spring(duration: 0.32, bounce: 0.45)
    /// A sheet or dialog arriving.
    static let sheet = Animation.snappy(duration: 0.32, extraBounce: 0.04)
    /// Small changes of state, such as a selection moving.
    static let quick = Animation.snappy(duration: 0.2)
    /// A bar growing to its value.
    static let grow = Animation.spring(duration: 0.55, bounce: 0.18)

    /// Whether the user asked for less movement.
    @MainActor static var isReduced: Bool { UIAccessibility.isReduceMotionEnabled }

    /// Runs a change with an animation, or at once when Reduce Motion is on.
    @MainActor static func animate(_ animation: Animation, _ change: () -> Void) {
        if isReduced { change() } else { withAnimation(animation, change) }
    }
}

extension View {
    /// Animates changes of a value, unless Reduce Motion is on.
    func motion<Value: Equatable>(_ animation: Animation, value: Value) -> some View {
        modifier(MotionModifier(animation: animation, value: value))
    }
}

/// Animates a value's changes while respecting Reduce Motion.
private struct MotionModifier<Value: Equatable>: ViewModifier {
    var animation: Animation
    var value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Adds the animation, or none.
    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}

/// Short taps the hand can feel.
@MainActor
enum Haptics {
    /// Something was saved or finished well.
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }

    /// Something went wrong or needs a second look.
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }

    /// A choice changed.
    static func select() { UISelectionFeedbackGenerator().selectionChanged() }
}
