//
// OverlayCenter.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Observation
import SwiftUI

/// Shows dialogs, pickers, toasts and the loading pill above everything else, sheets included.
/// Every question is an async call that returns the answer, or nil when the user backs out.
@MainActor
@Observable
final class OverlayCenter {
    /// Something covering the screen.
    enum Layer {
        case alert(AlertModel)
        case picker(PickerModel)
        case datePicker(DatePickerModel)
        case loading(String)
    }

    /// A layer with an identity, so it can animate in and out.
    struct Item: Identifiable {
        let id: Int
        let layer: Layer
    }

    /// A message at the top of the screen.
    struct Toast: Identifiable, Equatable {
        let id: Int
        let text: String
    }

    private(set) var items: [Item] = []
    private(set) var toast: Toast?

    @ObservationIgnored private var nextID = 0

    /// Shows a message with one button.
    func message(_ title: String, _ message: String, button: String = "OK") async {
        _ = await run(AlertModel(title: title, message: message, buttons: [button]))
    }

    /// Asks a yes or no question. A tap outside counts as no. `isDestructive` makes the yes button red.
    func confirm(_ title: String, _ message: String, cancel: String = "Cancel", confirm: String, isDestructive: Bool = false) async -> Bool {
        await run(AlertModel(title: title, message: message, buttons: [cancel, confirm], cancelIndex: 0,
                             isDestructive: isDestructive)) != nil
    }

    /// Asks before a form that was filled in is closed without saving.
    func confirmLeaving() async -> Bool {
        await confirm("Leave without saving?", "What you filled in will be lost.", cancel: "Keep editing", confirm: "Leave", isDestructive: true)
    }

    /// Asks for text. Returns the fields' texts in order.
    func prompt(_ title: String, message: String? = nil, fields: [AlertField], cancel: String = "Cancel", confirm: String) async -> [String]? {
        let model = AlertModel(title: title, message: message, buttons: [cancel, confirm], cancelIndex: 0, fields: fields)
        return await run(model) == nil ? nil : model.fields.map(\.text)
    }

    /// Offers a list to pick one from; a tap on a row picks it. Long lists can be searched.
    /// With `addNew`, typing a name that is not in the list offers to create it, and the created choice is returned.
    func pickOne<Value>(_ title: String, options: [PickerOption<Value>], selected: Value?, addNew: AddNew<Value>? = nil) async -> Value? {
        let current = options.firstIndex { $0.value == selected }
        let picked = await pick(title, options: options, selected: current.map { [$0] } ?? [], allowsMany: false,
                                confirm: "", addNew: addNew)
        return picked?.first
    }

    /// Offers a list to pick any number from. Returns the choices in list order, created ones last.
    func pickMany<Value>(_ title: String, options: [PickerOption<Value>], selected: Set<Value>, confirm: String = "Done",
                         addNew: AddNew<Value>? = nil) async -> [Value]? {
        let current = Set(options.indices.filter { selected.contains(options[$0].value) })
        return await pick(title, options: options, selected: current, allowsMany: true, confirm: confirm, addNew: addNew)
    }

    /// Shows a calendar. Returns the chosen day.
    func pickDate(_ date: Date, title: String = "Date") async -> Date? {
        hideKeyboard()
        return await withCheckedContinuation { continuation in
            let model = DatePickerModel(title: title, date: date)
            let id = add(.datePicker(model))
            model.onFinish { [weak self] result in
                self?.remove(id)
                continuation.resume(returning: result)
            }
        }
    }

    /// Covers the screen with a loading pill while the work runs.
    func withLoading<Result>(_ text: String, _ work: () async throws -> Result) async rethrows -> Result {
        hideKeyboard()
        let id = add(.loading(text))
        defer { remove(id) }
        return try await work()
    }

    /// Shows a message at the top for a while. It does not block anything, and a newer one replaces it.
    func toast(_ text: String, duration: Duration = .seconds(2)) {
        nextID += 1
        let new = Toast(id: nextID, text: text)
        Motion.animate(Motion.sheet) { toast = new }
        AccessibilityNotification.Announcement(text).post()
        Task {
            try? await Task.sleep(for: duration)
            guard toast == new else { return }
            Motion.animate(Motion.quick) { toast = nil }
        }
    }

    /// Closes every dialog and picker as cancelled, for when the session ends under them.
    func dismissAll() {
        for item in items {
            switch item.layer {
            case let .alert(model): model.close(nil)
            case let .picker(model): model.close(confirmed: false)
            case let .datePicker(model): model.close(nil)
            case .loading: break
            }
        }
    }

    /// The shared part of both pickers. Keeps the values beside the model, which only knows positions.
    private func pick<Value>(_ title: String, options: [PickerOption<Value>], selected: Set<Int>, allowsMany: Bool,
                             confirm: String, addNew: AddNew<Value>?) async -> [Value]? {
        var values = options.map(\.value)
        var create: (@MainActor (String) async -> PickerModel.Row?)?
        if let addNew {
            create = { name in
                guard let option = await addNew.create(name) else { return nil }
                values.append(option.value)
                return PickerModel.Row(label: option.label, detail: option.detail)
            }
        }
        let model = PickerModel(title: title, rows: options.map { .init(label: $0.label, detail: $0.detail) }, selected: selected,
                                allowsMany: allowsMany, confirmTitle: confirm, addNoun: addNew?.noun, create: create)
        hideKeyboard()
        let confirmed: Bool = await withCheckedContinuation { continuation in
            let id = add(.picker(model))
            model.onFinish { [weak self] confirmed in
                self?.hideKeyboard()
                self?.remove(id)
                continuation.resume(returning: confirmed)
            }
        }
        return confirmed ? model.selected.sorted().map { values[$0] } : nil
    }

    /// Shows a dialog and waits for the button. Nil means cancelled.
    private func run(_ model: AlertModel) async -> Int? {
        hideKeyboard()
        return await withCheckedContinuation { continuation in
            let id = add(.alert(model))
            model.onFinish { [weak self] button in
                self?.hideKeyboard()
                self?.remove(id)
                continuation.resume(returning: button)
            }
        }
    }

    /// Puts a layer on top.
    private func add(_ layer: Layer) -> Int {
        nextID += 1
        Motion.animate(Motion.sheet) { items.append(Item(id: nextID, layer: layer)) }
        return nextID
    }

    /// Takes a layer away.
    private func remove(_ id: Int) {
        Motion.animate(Motion.quick) { items.removeAll { $0.id == id } }
    }

    /// Ends editing on the page below, which would otherwise keep the keyboard up.
    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
