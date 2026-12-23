//
// OverlayModels.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation
import SwiftUI

/// A choice in a radio or checkbox alert.
struct PickerOption<Value: Hashable & Sendable>: Sendable {
    var value: Value
    var label: String
}

/// A text field in an alert.
struct AlertField: Sendable {
    /// The keyboard and masking to use.
    enum Style: Sendable {
        case text
        case email
        case password
    }

    var placeholder: String
    var text = ""
    var style = Style.text
}

/// An alert on screen, including what the user has typed or ticked so far.
@MainActor
@Observable
final class AlertModel {
    /// What sits between the message and the buttons.
    enum Content {
        case none
        case fields
        case radio
        case checkboxes
    }

    let title: String
    let message: String?
    let content: Content
    /// Button titles from left to right. Ionic draws the last one bold.
    let buttons: [String]
    /// Which button counts as cancel.
    let cancelIndex: Int?
    var fields: [AlertField]
    let options: [String]
    var selected: Set<Int>

    @ObservationIgnored private var finish: ((Int?) -> Void)?

    /// Describes an alert.
    init(title: String, message: String? = nil, content: Content = .none, buttons: [String], cancelIndex: Int? = nil,
         fields: [AlertField] = [], options: [String] = [], selected: Set<Int> = []) {
        self.title = title
        self.message = message
        self.content = content
        self.buttons = buttons
        self.cancelIndex = cancelIndex
        self.fields = fields
        self.options = options
        self.selected = selected
    }

    /// Sets what happens when the alert closes.
    func onFinish(_ action: @escaping (Int?) -> Void) { finish = action }

    /// Closes with a button, or with nil for a tap outside. Later calls do nothing.
    func close(_ button: Int?) {
        let action = finish
        finish = nil
        action?(button == cancelIndex ? nil : button)
    }
}

/// The date picker on screen.
@MainActor
@Observable
final class DatePickerModel {
    var date: Date
    @ObservationIgnored private var finish: ((Date?) -> Void)?

    /// Opens on a date.
    init(date: Date) { self.date = date }

    /// Sets what happens when the picker closes.
    func onFinish(_ action: @escaping (Date?) -> Void) { finish = action }

    /// Closes with the chosen date, or nil when cancelled. Later calls do nothing.
    func close(_ result: Date?) {
        let action = finish
        finish = nil
        action?(result)
    }
}
