//
// OverlayCenter.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Observation
import SwiftUI

/// Shows alerts, pickers, toasts and the loading spinner above everything else.
/// Every question is an async call that returns the answer, or nil when the user backs out.
@MainActor
@Observable
final class OverlayCenter {
    /// Something covering the screen.
    enum Layer {
        case alert(AlertModel)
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

    /// Asks a yes or no question. A tap outside counts as no.
    func confirm(_ title: String, _ message: String, cancel: String, confirm: String) async -> Bool {
        await run(AlertModel(title: title, message: message, buttons: [cancel, confirm], cancelIndex: 0)) != nil
    }

    /// Asks for text. Returns the fields' texts in order.
    func prompt(_ title: String, fields: [AlertField], cancel: String = "Cancel", confirm: String) async -> [String]? {
        let model = AlertModel(title: title, content: .fields, buttons: [cancel, confirm], cancelIndex: 0, fields: fields)
        return await run(model) == nil ? nil : model.fields.map(\.text)
    }

    /// Offers a list to pick one from. Pass nil for `cancel` when the hybrid has no cancel button.
    /// Also returns nil when the user confirms without a choice.
    func pickOne<Value>(_ title: String, options: [PickerOption<Value>], selected: Value?, cancel: String? = "Cancel",
                        confirm: String = "Select") async -> Value? {
        let current = options.firstIndex { $0.value == selected }
        let model = AlertModel(title: title, content: .radio, buttons: [cancel, confirm].compactMap { $0 },
                               cancelIndex: cancel == nil ? nil : 0, options: options.map(\.label),
                               selected: current.map { [$0] } ?? [])
        guard await run(model) != nil else { return nil }
        return model.selected.first.map { options[$0].value }
    }

    /// Offers a list to pick any number from. Returns the choices in list order.
    func pickMany<Value>(_ title: String, options: [PickerOption<Value>], selected: Set<Value>, cancel: String? = nil,
                         confirm: String = "Select") async -> [Value]? {
        let current = Set(options.indices.filter { selected.contains(options[$0].value) })
        let model = AlertModel(title: title, content: .checkboxes, buttons: [cancel, confirm].compactMap { $0 },
                               cancelIndex: cancel == nil ? nil : 0, options: options.map(\.label), selected: current)
        guard await run(model) != nil else { return nil }
        return model.selected.sorted().map { options[$0].value }
    }

    /// Shows the wheel picker. Returns the chosen day.
    func pickDate(_ date: Date) async -> Date? {
        hideKeyboard()
        return await withCheckedContinuation { continuation in
            let model = DatePickerModel(date: date)
            let id = add(.datePicker(model), animation: IonicMotion.picker)
            model.onFinish { [weak self] result in
                self?.remove(id, animation: IonicMotion.picker)
                continuation.resume(returning: result)
            }
        }
    }

    /// Covers the screen with a spinner while the work runs.
    func withLoading<Result>(_ text: String, _ work: () async throws -> Result) async rethrows -> Result {
        hideKeyboard()
        let id = add(.loading(text), animation: IonicMotion.dialog)
        defer { remove(id, animation: IonicMotion.dialog) }
        return try await work()
    }

    /// Shows a message at the top for a while. It does not block anything, and a newer one replaces it.
    func toast(_ text: String, duration: Duration = .seconds(2)) {
        nextID += 1
        let new = Toast(id: nextID, text: text)
        withAnimation(IonicMotion.toastIn) { toast = new }
        AccessibilityNotification.Announcement(text).post()
        Task {
            try? await Task.sleep(for: duration)
            guard toast == new else { return }
            withAnimation(IonicMotion.toastOut) { toast = nil }
        }
    }

    /// Closes every alert and picker as cancelled, for when the session ends under them.
    func dismissAll() {
        for item in items {
            switch item.layer {
            case let .alert(model): model.close(nil)
            case let .datePicker(model): model.close(nil)
            case .loading: break
            }
        }
    }

    /// Shows an alert and waits for the button. Nil means cancelled.
    private func run(_ model: AlertModel) async -> Int? {
        hideKeyboard()
        return await withCheckedContinuation { continuation in
            let id = add(.alert(model), animation: IonicMotion.dialog)
            model.onFinish { [weak self] button in
                self?.hideKeyboard()
                self?.remove(id, animation: IonicMotion.dialog)
                continuation.resume(returning: button)
            }
        }
    }

    /// Puts a layer on top.
    private func add(_ layer: Layer, animation: Animation) -> Int {
        nextID += 1
        withAnimation(animation) { items.append(Item(id: nextID, layer: layer)) }
        return nextID
    }

    /// Takes a layer away.
    private func remove(_ id: Int, animation: Animation) {
        withAnimation(animation) { items.removeAll { $0.id == id } }
    }

    /// Ends editing on the page below, which would otherwise keep the keyboard up.
    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
