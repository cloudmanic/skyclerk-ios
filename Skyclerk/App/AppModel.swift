//
// AppModel.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// The app's shared state and the actions that touch more than one screen.
/// Screens read it with `@Environment(AppModel.self)`.
@MainActor
@Observable
final class AppModel {
    let session: SessionStore
    let api: SkyclerkAPI
    let router: Router
    let overlays = OverlayCenter()
    let ledger: LedgerStore
    let receipts: ReceiptStore
    let purchases: PurchaseService
    let location: LocationProvider

    /// The signed-in user, once loaded.
    private(set) var user: User?
    /// The entry being added. Stays in place after saving, so the editor does not empty itself while it slides away.
    private(set) var draft = EntryDraft(kind: .income)
    /// While another account's data loads, empty lists do not mean there is nothing. Only `switchAccount` writes it.
    var isSwitchingAccount = false
    /// Whether the form in the open sheet holds something that is not saved. The form keeps this up to date.
    var sheetHasChanges = false
    /// Goes up whenever the books on screen may differ from the server's: an entry, contact, category or label changed,
    /// or another account was opened. Screens reload with `.task(id: app.booksVersion)`.
    private(set) var booksVersion = 0

    @ObservationIgnored let ping: PingMonitor
    /// The quick action being carried out. Only `perform` writes it.
    @ObservationIgnored var quickAction: Task<Void, Never>?
    /// The stars that are on their way to the server.
    @ObservationIgnored var starChanges = StarChanges()

    /// Wires everything together. See AppModel+Live for the real and sample-data versions.
    init(transport: any HTTPTransport, tokens: any TokenStore, defaults: UserDefaults, tracker: any Tracker,
         location: LocationProvider) {
        session = SessionStore(tokens: tokens, defaults: defaults)
        api = SkyclerkAPI(transport: transport, session: session, tracker: tracker)
        router = Router(flow: session.isSignedIn ? .home : .signedOut)
        ledger = LedgerStore(api: api)
        receipts = ReceiptStore(api: api)
        purchases = PurchaseService(api: api, defaults: defaults)
        ping = PingMonitor(api: api)
        self.location = location
        purchases.onSubscribed = { [weak self] in self?.subscriptionUpdated() }
    }

    /// The user's accounts in the order every list shows them. The first one is opened when none was chosen.
    var accounts: [Account] { user?.accounts.starredFirst ?? [] }
    var hasSeveralAccounts: Bool { (user?.accounts.count ?? 0) > 1 }

    /// The account whose books are on screen.
    var activeAccount: Account? { user?.accounts.first { $0.id == session.accountID } }

    /// Opens the three ways to add.
    func openAddChooser() { router.present(.addChooser) }

    /// Starts a fresh entry and opens the editor for it.
    func addEntry(_ kind: EntryKind) {
        draft = EntryDraft(kind: kind)
        router.present(.entryEditor(.add(kind)))
    }

    /// Opens the editor on an entry that exists.
    func editEntry(id: Int) { router.present(.entryEditor(.edit(id: id))) }

    /// Opens the Snap!Clerk sheet.
    func snapReceipt() { router.present(.snapReceipt) }

    /// Tells every screen that shows the books to load them again.
    func booksChanged() { booksVersion += 1 }

    /// Replaces the loaded user, or clears it on sign-out.
    func setUser(_ user: User?) { self.user = user }

    /// Empties the entry being added.
    func discardDraft() { draft = EntryDraft(kind: .income) }

    /// Shows an account's new name right away.
    func accountRenamed(_ account: Account) {
        guard let index = user?.accounts.firstIndex(where: { $0.id == account.id }) else { return }
        user?.accounts[index] = account
    }
}
