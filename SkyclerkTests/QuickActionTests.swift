//
// QuickActionTests.swift
//
// Created on 2026-12-29.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// What a long press on the app's icon leads to.
@MainActor
struct QuickActionTests {
    /// A server whose user has a single account.
    private static func oneAccountServer() -> StubTransport {
        StubTransport { request in
            guard request.url!.path() == "/oauth/me" else { return .init(status: 404) }
            return .init(body: #"{"id":3,"first_name":"Jane","last_name":"Doe","accounts":[{"id":7,"owner_id":3,"name":"First"}]}"#)
        }
    }

    /// Waits for a picker and returns it.
    private func picker(in app: AppModel) async -> PickerModel? {
        /// The picker on screen, if there is one.
        func current() -> PickerModel? {
            for item in app.overlays.items { if case let .picker(model) = item.layer { return model } }
            return nil
        }
        _ = await Make.eventually { current() != nil }
        return current()
    }

    /// Waits for a dialog and returns it.
    private func dialog(in app: AppModel) async -> AlertModel? {
        /// The dialog on screen, if there is one.
        func current() -> AlertModel? {
            for item in app.overlays.items { if case let .alert(model) = item.layer { return model } }
            return nil
        }
        _ = await Make.eventually { current() != nil }
        return current()
    }

    /// iOS reads the menu from the Info.plist, so every type there has to be one the app knows, in the order it shows.
    @Test func menuMatchesTheApp() throws {
        let items = try #require(Bundle.main.object(forInfoDictionaryKey: "UIApplicationShortcutItems") as? [[String: Any]])
        #expect(items.compactMap { $0["UIApplicationShortcutItemType"] as? String } == QuickAction.allCases.map(\.rawValue))
        #expect(items.compactMap { $0["UIApplicationShortcutItemTitle"] as? String } == ["Snap!Clerk", "Add Expense", "Add Income"])
    }

    /// With one account there is nothing to ask: each choice opens its own form.
    @Test(arguments: [(QuickAction.snapReceipt, Sheet.snapReceipt), (.addExpense, .entryEditor(.add(.expense))),
                      (.addIncome, .entryEditor(.add(.income)))])
    func oneAccount(action: QuickAction, sheet: Sheet) async {
        let app = Make.app(Self.oneAccountServer())
        app.perform(action)
        #expect(await Make.eventually { app.router.sheet == sheet })
        #expect(app.overlays.items.isEmpty && app.session.accountID == 7)
    }

    /// With several accounts it asks first, also right after launch, and the form belongs to the chosen one.
    @Test func severalAccounts() async throws {
        let app = Make.app(Make.server())
        app.router.push(.entry(id: 41), in: .ledger)
        app.perform(.addExpense)
        let picker = try #require(await picker(in: app))
        #expect(picker.title == "Which account?" && picker.rows.map(\.label) == ["First", "Second"] && picker.selected == [0])
        #expect(app.router.sheet == nil)
        picker.tap(1)
        #expect(await Make.eventually { app.router.sheet == .entryEditor(.add(.expense)) })
        #expect(app.session.accountID == 8 && app.draft.kind == .expense)
        #expect(app.router.path(for: .ledger).isEmpty, "An entry of the other account must not stay open")
    }

    /// Choosing the open account keeps the screens that were open.
    @Test func sameAccount() async throws {
        let app = Make.app(Make.server())
        app.router.push(.entry(id: 41), in: .ledger)
        app.perform(.snapReceipt)
        try #require(await picker(in: app)).tap(0)
        #expect(await Make.eventually { app.router.sheet == .snapReceipt })
        #expect(app.session.accountID == 7 && app.router.path(for: .ledger) == [.entry(id: 41)])
    }

    /// Backing out of the question adds nothing and changes nothing.
    @Test func cancelled() async throws {
        let app = Make.app(Make.server())
        app.perform(.addIncome)
        try #require(await picker(in: app)).close(confirmed: false)
        await app.quickAction?.value
        #expect(app.router.sheet == nil && app.session.accountID == 7)
    }

    /// A second choice replaces the first one's question instead of asking twice.
    @Test func newerChoiceWins() async throws {
        let app = Make.app(Make.server())
        app.perform(.addIncome)
        _ = try #require(await picker(in: app))
        let first = app.quickAction
        app.perform(.snapReceipt)
        await first?.value
        try #require(await picker(in: app)).tap(0)
        #expect(await Make.eventually { app.router.sheet == .snapReceipt })
        #expect(app.overlays.items.isEmpty)
    }

    /// A form that was filled in is closed only after a yes.
    @Test func asksBeforeLosingWork() async throws {
        let app = Make.app(Self.oneAccountServer())
        app.addEntry(.income)
        app.draft.note = "Lunch"
        app.sheetHasChanges = true
        app.perform(.addExpense)
        try #require(await dialog(in: app)).close(0)
        await app.quickAction?.value
        #expect(app.router.sheet == .entryEditor(.add(.income)) && app.draft.note == "Lunch")
        app.perform(.addExpense)
        try #require(await dialog(in: app)).close(1)
        #expect(await Make.eventually { app.router.sheet == .entryEditor(.add(.expense)) })
        #expect(app.draft.note.isEmpty)
    }

    /// Without the accounts it says why and opens nothing, because the entry could end up in the wrong books.
    @Test func offline() async throws {
        let app = Make.app(StubTransport(status: 500))
        app.perform(.addExpense)
        let dialog = try #require(await dialog(in: app))
        #expect(dialog.title == "Oops!")
        dialog.close(0)
        await app.quickAction?.value
        #expect(app.router.sheet == nil)
    }

    /// Signed out or with payment due there is nothing to add to.
    @Test func nothingToAddTo() {
        let app = Make.app(Make.server(), signedIn: false)
        app.perform(.addExpense)
        #expect(app.quickAction == nil && app.router.flow == .signedOut)
        let unpaid = Make.app(Make.server())
        unpaid.router.show(.paywall)
        unpaid.perform(.addExpense)
        #expect(unpaid.quickAction == nil && unpaid.router.sheet == nil)
    }
}
