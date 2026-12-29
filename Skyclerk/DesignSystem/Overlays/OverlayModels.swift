//
// OverlayModels.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation
import SwiftUI

/// A choice in a picker. `detail` is a quiet second line.
struct PickerOption<Value: Hashable & Sendable>: Sendable {
    var value: Value
    var label: String
    var detail: String?

    /// Creates a choice.
    init(value: Value, label: String, detail: String? = nil) {
        self.value = value
        self.label = label
        self.detail = detail
    }
}

/// Lets a picker create a choice that is not in the list, from the text typed into its search box.
struct AddNew<Value: Hashable & Sendable> {
    /// What the thing is called, e.g. "category". The picker shows "Add category “Travel”".
    var noun: String
    /// Creates the thing and returns its choice, or nil when it failed. Show your own error first.
    var create: @MainActor (String) async -> PickerOption<Value>?

    /// Describes how to add a choice.
    init(_ noun: String, create: @escaping @MainActor (String) async -> PickerOption<Value>?) {
        self.noun = noun
        self.create = create
    }
}

/// A text field in a prompt.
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

/// A dialog on screen: a message, a question or a prompt, including what the user has typed so far.
@MainActor
@Observable
final class AlertModel {
    let title: String
    let message: String?
    /// Button titles from left to right. The last one is the main one.
    let buttons: [String]
    /// Which button counts as cancel.
    let cancelIndex: Int?
    /// Draws the main button in the danger style.
    let isDestructive: Bool
    var fields: [AlertField]

    @ObservationIgnored private var finish: ((Int?) -> Void)?

    /// Describes a dialog.
    init(title: String, message: String? = nil, buttons: [String], cancelIndex: Int? = nil, isDestructive: Bool = false,
         fields: [AlertField] = []) {
        self.title = title
        self.message = message
        self.buttons = buttons
        self.cancelIndex = cancelIndex
        self.isDestructive = isDestructive
        self.fields = fields
    }

    /// Sets what happens when the dialog closes.
    func onFinish(_ action: @escaping (Int?) -> Void) { finish = action }

    /// Closes with a button, or with nil for a tap outside. Later calls do nothing.
    func close(_ button: Int?) {
        let action = finish
        finish = nil
        action?(button == cancelIndex ? nil : button)
    }
}

/// A picker on screen. It knows rows by position; `OverlayCenter` maps them back to values.
@MainActor
@Observable
final class PickerModel {
    /// One row of the list.
    struct Row: Equatable, Sendable {
        var label: String
        var detail: String?
    }

    let title: String
    let allowsMany: Bool
    let confirmTitle: String
    /// The noun for "Add …", or nil when nothing can be added.
    let addNoun: String?
    private(set) var rows: [Row]
    var selected: Set<Int>
    var query = ""
    /// True while a new choice is being created.
    private(set) var isAdding = false

    @ObservationIgnored private var finish: ((Bool) -> Void)?
    @ObservationIgnored private let create: (@MainActor (String) async -> Row?)?

    /// Describes a picker.
    init(title: String, rows: [Row], selected: Set<Int>, allowsMany: Bool, confirmTitle: String,
         addNoun: String? = nil, create: (@MainActor (String) async -> Row?)? = nil) {
        self.title = title
        self.rows = rows
        self.selected = selected
        self.allowsMany = allowsMany
        self.confirmTitle = confirmTitle
        self.addNoun = addNoun
        self.create = create
    }

    /// The typed text without spaces around it.
    var trimmedQuery: String { query.trimmingCharacters(in: .whitespaces) }

    /// The positions of the rows that match the search.
    var matches: [Int] {
        let needle = trimmedQuery
        return rows.indices.filter { needle.isEmpty || rows[$0].label.localizedCaseInsensitiveContains(needle) }
    }

    /// Whether to offer adding the typed text: only when adding is possible and no row has exactly that name.
    var offersAdd: Bool {
        let name = trimmedQuery
        return create != nil && !name.isEmpty && !rows.contains { $0.label.compare(name, options: .caseInsensitive) == .orderedSame }
    }

    /// A search box is worth its room in long lists and wherever something can be added.
    var showsSearch: Bool { create != nil || rows.count > 7 }

    /// Handles a tap on a row. A single-choice picker closes with it.
    func tap(_ index: Int) {
        if allowsMany {
            selected.formSymmetricDifference([index])
        } else {
            selected = [index]
            close(confirmed: true)
        }
    }

    /// Creates a choice from the typed text and selects it.
    func addTyped() async {
        guard offersAdd, !isAdding, let create else { return }
        isAdding = true
        let row = await create(trimmedQuery)
        isAdding = false
        guard let row else { return }
        rows.append(row)
        query = ""
        tap(rows.count - 1)
    }

    /// Sets what happens when the picker closes.
    func onFinish(_ action: @escaping (Bool) -> Void) { finish = action }

    /// Closes, confirmed or cancelled. Later calls do nothing.
    func close(confirmed: Bool) {
        let action = finish
        finish = nil
        action?(confirmed)
    }
}

/// The date picker on screen.
@MainActor
@Observable
final class DatePickerModel {
    let title: String
    var date: Date
    @ObservationIgnored private var finish: ((Date?) -> Void)?

    /// Opens on a date.
    init(title: String, date: Date) {
        self.title = title
        self.date = date
    }

    /// Sets what happens when the picker closes.
    func onFinish(_ action: @escaping (Date?) -> Void) { finish = action }

    /// Closes with the chosen date, or nil when cancelled. Later calls do nothing.
    func close(_ result: Date?) {
        let action = finish
        finish = nil
        action?(result)
    }
}
