//
// AccountSettingsModel.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The checks on an account's name.
enum AccountName {
    /// The server's limit.
    static let maximumLength = 50

    /// What is wrong with the name of an account that exists, or nil.
    static func problem(_ name: String) -> String? {
        name.trimmed.isEmpty ? "Account name can not be empty." : name.trimmed.count > maximumLength ? "The name is too long." : nil
    }

    /// What is wrong with the name for another account, or nil. The server accepts any name, so this is the only check.
    static func problem(_ name: String, besides accounts: [Account]) -> String? {
        if name.trimmed.isEmpty { return "Please enter an account name." }
        if accounts.contains(where: { $0.name.trimmed.lowercased() == name.trimmed.lowercased() }) { return "Account name is already in use." }
        return problem(name)
    }
}

/// An account's name and currency while they are being edited.
struct AccountForm: Equatable {
    var name: String
    var currency: String
    /// The locale that goes with the currency.
    var locale: String

    /// Starts with what is saved.
    init(_ account: Account) {
        name = account.name
        currency = account.currency
        locale = account.locale
    }

    /// The currency in words. An account can have one that the list does not offer.
    var currencyName: String { Currency.named(currency)?.name ?? currency }

    /// Takes a currency with its locale. Choosing the current one again keeps the account's own locale.
    mutating func choose(_ choice: Currency) {
        guard choice.code != currency else { return }
        (currency, locale) = (choice.code, choice.locale)
    }

    /// Whether there is something to save.
    func differs(from account: Account) -> Bool { name.trimmed != account.name || currency != account.currency || locale != account.locale }

    /// The account with the changes, to write amounts the way they will look.
    func applied(to account: Account) -> Account {
        var account = account
        (account.name, account.currency, account.locale) = (name.trimmed, currency, locale)
        return account
    }

    /// Saves the form and shows the result everywhere.
    @MainActor func save(_ app: AppModel) async throws {
        let before = app.activeAccount
        let saved = try await app.api.updateAccount { $0 = applied(to: $0) }
        app.accountRenamed(saved)
        if saved.currency != before?.currency || saved.locale != before?.locale { app.booksChanged() }
    }
}

extension AppModel {
    /// Asks for a name, creates another account under the same subscription and opens it.
    /// A name that will not do is asked for again with the typed text in place.
    func addAccount() async {
        var name = ""
        var message = "For another business, at no extra cost. It opens with empty books."
        while true {
            let field = AlertField(placeholder: "Account name", text: name)
            guard let typed = await overlays.prompt("Add account", message: message, fields: [field], confirm: "Add")?.first else { return }
            name = typed.trimmed
            guard let problem = AccountName.problem(name, besides: accounts) else { break }
            Haptics.warning()
            message = problem
        }
        var created: Account?
        guard await succeeds({
            created = try await overlays.withLoading("Setting up \(name)…") { try await api.createAccount(name: name) }
        }), let created else { return }
        // The switch needs the account in the list to show its name, and it must not depend on another request.
        if var user {
            user.accounts.append(created)
            setUser(user)
        }
        router.popToRoot()
        Haptics.success()
        overlays.toast("\(created.name) is open.")
        await switchAccount(to: created.id)
        await refresh()
    }

    /// Lets the owner pick who owns the account from here on. Their own settings close with it.
    func handOver(among people: [User]) async {
        let others = people.filter { $0.id != activeAccount?.ownerID }
        guard !others.isEmpty else {
            return await overlays.message("Nobody to hand it to", "Invite the person under Users first. Once they have joined, you can make them the owner.")
        }
        let options = others.map { PickerOption(value: $0.id, label: $0.listName, detail: $0.email) }
        guard let id = await overlays.pickOne("Who is the new owner?", options: options, selected: nil),
              let person = others.first(where: { $0.id == id }) else { return }
        guard await overlays.confirm(
            "Make \(person.listName) the owner?",
            "Are you sure you want to change the owner? You will not be able to access account or billing settings after this.",
            confirm: "Change owner", isDestructive: true) else { return }
        guard await succeeds({
            accountRenamed(try await overlays.withLoading("Changing the owner…") { try await api.updateAccount { $0.ownerID = id } })
        }) else { return }
        Haptics.success()
        overlays.toast("\(person.listName) is the owner of this account.")
        router.popToRoot()
    }

    /// Deletes everything in the account after one last question. Returns whether it was done.
    func clearAccountAfterAsking() async -> Bool {
        guard await overlays.confirm(
            "Clear \(activeAccount?.name ?? "this account")?",
            "Are you sure you want to clear this account? ALL DATA WILL BE LOST FOREVER.",
            confirm: "Clear it", isDestructive: true) else { return false }
        guard await succeeds({ try await overlays.withLoading("Clearing the account…") { try await api.clearAccount() } }) else { return false }
        booksChanged()
        overlays.toast("The account is empty.")
        await reloadLists()
        return true
    }

    /// Deletes the account after one last question, then opens another one or signs out.
    func closeAccountAfterAsking() async {
        let name = activeAccount?.name ?? "this account"
        guard await overlays.confirm(
            "Close \(name)?", "Are you sure you want to delete this account? ALL DATA WILL BE LOST FOREVER.",
            confirm: "Close it", isDestructive: true) else { return }
        var left: [Account] = []
        guard await succeeds({ left = try await overlays.withLoading("Closing the account…") { try await api.deleteAccount() } }) else { return }
        await accountClosed(left: left)
        // Last, because signing out closes every open dialog.
        await overlays.message("Account closed", "\(name) and everything in it has been deleted.")
    }
}
