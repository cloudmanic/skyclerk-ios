//
// AppModel+Home.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Everything that changes what Home shows.
extension AppModel {
    /// Loads the user, then the total, ledger and receipts of the active account.
    func refreshHome() async {
        guard let token = session.token else { return }
        guard let user = try? await api.me(), session.token == token else { return }
        setUser(user)
        home.headerMode = user.accounts.count > 1 ? .account : .columns
        if activeAccount == nil, let first = user.accounts.first { session.select(accountID: first.id) }
        await reloadLists()
    }

    /// Loads the total, ledger and receipts again from page one. Pull to refresh uses this.
    func reloadLists() async {
        async let ledgerDone: Void = ledger.reload()
        async let receiptsDone: Void = receipts.reload()
        _ = await (ledgerDone, receiptsDone)
    }

    /// Opens the Ledger tab, which also clears the search and filter. The segment button calls this.
    func openLedgerTab() {
        home.tab = .ledger
        home.searchText = ""
        ledger.setQuery(kind: nil, search: "")
        Task { await reloadLists() }
    }

    /// Handles ALL (nil), INCOME and EXPENSES in the footer. A search stays in effect.
    func filterLedger(_ kind: EntryKind?) {
        home.tab = .ledger
        ledger.setQuery(kind: kind, search: ledger.search)
        Task { await reloadLists() }
    }

    /// Runs the text in the search field. An empty text shows everything again.
    func runSearch() {
        ledger.setQuery(kind: nil, search: home.searchText)
        Task { await reloadLists() }
    }

    /// Goes back to Home, clears the filter and search, reloads and says the entry was saved.
    func ledgerEntryCreated() { returnToFreshLedger(toast: "Your ledger entry has been saved.") }

    /// Goes back to Home, clears the filter and search, reloads and says the entry was deleted.
    func ledgerEntryDeleted() { returnToFreshLedger(toast: "Your ledger entry has been deleted.") }

    /// Goes back to Home at once and uploads in the background.
    func submitReceipt(_ upload: ReceiptUpload) {
        router.popToRoot()
        overlays.toast("Uploading receipt... (You can close the app)", duration: .seconds(3))
        Task {
            do {
                try await receipts.submit(upload)
            } catch {
                await overlays.message("Oops!", error.userMessage)
            }
        }
    }

    /// Opens the Ledger tab and thanks the user. The purchase service calls this.
    func subscriptionUpdated() {
        home.tab = .ledger
        if router.root == .paywall {
            router.show(.home)
            Task { await refreshHome() }
        } else {
            router.popToRoot()
        }
        overlays.toast("Your Subscription has been updated. Thanks!")
    }

    /// Leaves the paywall, whichever way it was opened.
    func leavePaywall() {
        guard router.root == .paywall else { return router.back() }
        router.show(.home)
        Task { await refreshHome() }
    }

    /// Handles a tap on the footer logo: offers the account switcher when the account name is on screen.
    func footerLogoTapped() async {
        let showsAccountName = home.tab == .snapClerk || (home.tab != .settings && home.headerMode == .account)
        guard hasSeveralAccounts, showsAccountName else { return }
        let options = accounts.map { PickerOption(value: $0.id, label: $0.name) }
        guard let id = await overlays.pickOne("Your Accounts", options: options, selected: session.accountID,
                                              cancel: nil, confirm: "Switch Account") else { return }
        await switchAccount(to: id)
    }

    /// Shows another account's books. The filter and search stay in effect.
    func switchAccount(to id: Int) async {
        guard id != session.accountID else { return await reloadLists() }
        session.select(accountID: id)
        // One account's rows must never sit under another's name, even if the reload fails.
        ledger.clearRows()
        receipts.reset()
        home.isSwitchingAccount = true
        defer { home.isSwitchingAccount = false }
        await reloadLists()
    }

    /// The shared end of creating and deleting an entry.
    private func returnToFreshLedger(toast: String) {
        router.popToRoot()
        home.searchText = ""
        ledger.setQuery(kind: nil, search: "")
        overlays.toast(toast)
        Task { await refreshHome() }
    }
}
