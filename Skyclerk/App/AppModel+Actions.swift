//
// AppModel+Actions.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// What screens call after something changed, instead of reloading and navigating by hand.
extension AppModel {
    /// Loads the user, then the total, ledger and receipts of the active account.
    func refresh() async {
        guard session.token != nil, (try? await loadUser()) == true else { return }
        await reloadLists()
    }

    /// Loads the user and makes sure one of their accounts is open. False when the answer came too late to use.
    func loadUser() async throws -> Bool {
        let token = session.token, accountID = session.accountID, finishedStars = starChanges.finished
        var user = try await api.me()
        // An answer that was asked for before the user signed out or opened another account describes the past.
        // Using it could drop an account that was just added and open the first one instead.
        guard session.token == token, session.accountID == accountID else { return false }
        keepNewerStars(in: &user, since: finishedStars)
        setUser(user)
        if activeAccount == nil, let first = accounts.first { session.select(accountID: first.id) }
        return true
    }

    /// Loads the total, ledger and receipts again from page one. Pull to refresh uses this.
    func reloadLists() async {
        async let ledgerDone: Void = ledger.reload()
        async let receiptsDone: Void = receipts.reload()
        _ = await (ledgerDone, receiptsDone)
    }

    /// Filters the ledger by kind (nil for all) and search text, and loads it again.
    func filterLedger(kind: EntryKind?, search: String) async {
        ledger.setQuery(kind: kind, search: search)
        await ledger.reload()
    }

    /// Closes the editor, clears the ledger's filter so the entry can be seen, reloads and says it was saved.
    func entryCreated() { finishEntry(toast: "Your ledger entry has been saved.", clearsFilter: true) }

    /// Closes the editor, reloads and says the entry was updated.
    func entryUpdated() { finishEntry(toast: "Your ledger entry has been updated.", clearsFilter: false) }

    /// Leaves the entry's screens, reloads and says the entry was deleted.
    func entryDeleted() {
        router.popToRoot()
        finishEntry(toast: "Your ledger entry has been deleted.", clearsFilter: false)
    }

    /// Closes the sheet at once, shows Snap!Clerk and uploads in the background.
    func submitReceipt(_ upload: ReceiptUpload) {
        router.dismissSheet()
        router.open(.snapClerk)
        overlays.toast("Uploading receipt... (You can close the app)", duration: .seconds(3))
        Task {
            do {
                try await receipts.submit(upload)
                Haptics.success()
            } catch {
                await overlays.message("Oops!", error.userMessage)
            }
        }
    }

    /// Returns to the app and thanks the user. The purchase service calls this.
    func subscriptionUpdated() {
        if router.flow == .paywall {
            router.show(.home)
            Task { await refresh() }
        } else {
            router.popToRoot()
        }
        Haptics.success()
        overlays.toast("Your Subscription has been updated. Thanks!")
    }

    /// Leaves the paywall, whichever way it was opened. Only offer it when `Billing.isTrial`.
    func leavePaywall() {
        guard router.flow == .paywall else { return router.back() }
        router.show(.home)
        Task { await refresh() }
    }

    /// Offers the user's accounts and switches to the chosen one. Does nothing with a single account.
    func pickAccount() async {
        guard hasSeveralAccounts, let id = await askForAccount("Your accounts") else { return }
        await switchAccount(to: id)
    }

    /// Offers the user's accounts. Nil when they back out.
    func askForAccount(_ title: String) async -> Int? {
        let options = accounts.map { PickerOption(value: $0.id, label: $0.name, detail: $0.isStarred ? "Starred" : nil) }
        return await overlays.pickOne(title, options: options, selected: session.accountID)
    }

    /// Shows another account's books. The ledger's filter and search stay in effect. `onOpen` runs once the account is
    /// the active one, while its books still load.
    func switchAccount(to id: Int, onOpen: () -> Void = {}) async {
        guard id != session.accountID else { return await reloadLists() }
        session.select(accountID: id)
        router.popAccountItems()
        // One account's rows must never sit under another's name, even if the reload fails.
        ledger.clearRows()
        receipts.reset()
        isSwitchingAccount = true
        defer { isSwitchingAccount = false }
        booksChanged()
        onOpen()
        await reloadLists()
    }

    /// Continues after the active account was closed: opens one of the accounts that are left, or signs out when none is.
    func accountClosed(left: [Account]) async {
        guard let next = left.starredFirst.first else { return logOut() }
        router.popToRoot()
        await switchAccount(to: next.id)
        await refresh()
    }

    /// The shared end of saving and deleting an entry.
    private func finishEntry(toast: String, clearsFilter: Bool) {
        router.dismissSheet()
        if clearsFilter { ledger.setQuery(kind: nil, search: "") }
        Haptics.success()
        overlays.toast(toast)
        booksChanged()
        Task { await refresh() }
    }
}
