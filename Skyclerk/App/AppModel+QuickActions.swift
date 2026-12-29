//
// AppModel+QuickActions.swift
//
// Created on 2026-12-29.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// What a long press on the app's icon leads to.
extension AppModel {
    /// Asks which account to add to when there are several, then opens the form. A newer choice replaces one that is
    /// still asking. Signed out or on the forced paywall there is nothing to add to, so it does nothing.
    func perform(_ action: QuickAction) {
        guard router.flow == .home else { return }
        quickAction?.cancel()
        overlays.dismissAll()
        quickAction = Task {
            guard await leaveSheet(), let accountID = await chooseAccount(), !Task.isCancelled, router.flow == .home else { return }
            guard accountID != session.accountID else { return open(action) }
            // The other account does not have the entries and contacts that are open.
            router.popAllToRoot()
            // A task of its own, because a newer choice must not stop these books from loading.
            Task { await switchAccount(to: accountID) { open(action) } }
        }
    }

    /// Opens the form for a quick action.
    private func open(_ action: QuickAction) {
        switch action {
        case .snapReceipt: snapReceipt()
        case .addExpense: addEntry(.expense)
        case .addIncome: addEntry(.income)
        }
    }

    /// Closes the open sheet, after a question when something would be lost. False when the user keeps it.
    private func leaveSheet() async -> Bool {
        guard router.sheet != nil else { return true }
        if sheetHasChanges {
            guard await overlays.confirmLeaving(), !Task.isCancelled else { return false }
            draft.files.cancel()
        }
        router.dismissSheet()
        // The same form opened again before the old one is gone would keep the old one's state.
        try? await Task.sleep(for: .milliseconds(400))
        return true
    }

    /// The account to add to: the only one, or the one the user picks. Nil when they back out or the accounts cannot be
    /// loaded. Right after launch they are not known yet, and guessing could put an entry in the wrong books.
    private func chooseAccount() async -> Int? {
        if user == nil {
            do {
                _ = try await overlays.withLoading("Opening your books…") { try await loadUser() }
            } catch {
                if !Task.isCancelled, router.flow == .home { await overlays.message("Oops!", error.userMessage) }
                return nil
            }
        }
        guard !Task.isCancelled, router.flow == .home else { return nil }
        return hasSeveralAccounts ? await askForAccount("Which account?") : session.accountID
    }
}
