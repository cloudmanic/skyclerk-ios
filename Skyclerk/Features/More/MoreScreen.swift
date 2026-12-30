//
// MoreScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The last place: who is signed in, the accounts, every settings screen, help and the way out.
struct MoreScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @Environment(\.openURL) private var openURL
    @State private var billing = AccountLoader<Billing>()
    @State private var didFail = false

    var body: some View {
        Screen("More", headline: "Everything else.", width: .wide) {
            MorePerson()
        } content: {
            if app.user == nil, didFail {
                ErrorState("We could not load your account. Please check your connection and try again.") { Task { await load() } }
            }
            if app.hasSeveralAccounts { MoreAccounts(accounts: app.accounts, openID: app.session.accountID) }
            Columns {
                VStack(spacing: Metrics.sectionGap) {
                    you
                    if layout != .compact { help }
                }
                VStack(spacing: Metrics.sectionGap) {
                    business
                    books
                    if layout == .compact { help }
                }
            }
            later
            foot
        }
        .task(id: "\(app.booksVersion) \(app.user?.id ?? 0) \(app.isAccountOwner)") { await load() }
    }

    private var you: some View {
        RowGroup("You") {
            NavRow("Profile", subtitle: "Your name and email", icon: "person") { app.router.push(.profile) }
            NavRow("Password", icon: "lock") { app.router.push(.password) }
        }
    }

    private var business: some View {
        RowGroup("Your business") {
            if app.isAccountOwner {
                NavRow("Account settings", subtitle: "Name, currency and owner", icon: "building.2") { app.router.push(.accountSettings) }
            }
            NavRow("Users", subtitle: "Who can open these books", icon: "person.2") { app.router.push(.users) }
            if app.isAccountOwner {
                NavRow("Billing", icon: "creditcard", value: billing.value.map { BillingSummary($0).shortStatus }) { app.router.push(.billing) }
                if !app.hasSeveralAccounts { AddRow("Add account") { await app.addAccount() } }
            }
        }
    }

    private var books: some View {
        RowGroup("Your books") {
            NavRow("Contacts", subtitle: "Everyone you pay or bill", icon: "person.crop.square") { app.router.push(.contacts) }
            NavRow("Categories & labels", subtitle: "How your entries are sorted", icon: "tag") { app.router.push(.categoriesAndLabels) }
        }
    }

    private var help: some View {
        RowGroup("Help") {
            NavRow("Help & support", subtitle: "Write to us, or read the guides", icon: "bubble.left") { app.router.push(.support) }
            NavRow("Terms of service", icon: "doc.text") { openURL(AppConfig.Links.termsOfService) }
            NavRow("Privacy policy", icon: "hand.raised") { openURL(AppConfig.Links.privacyPolicy) }
        }
    }

    /// What Skyclerk will do one day. Nothing here can be tapped.
    private var later: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Coming later").type(Typography.business).foregroundStyle(Theme.ink2).accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    LaterChip("Invoices")
                    LaterChip("Time Tracking")
                    PenArrow(from: UnitPoint(x: 0.88, y: 0.67), bend: UnitPoint(x: 0.47, y: 0.83), to: UnitPoint(x: 0.09, y: 0.5), weight: 0.9)
                        .frame(width: 34, height: 24)
                    HandNote("we’re on it").fixedSize()
                }
                VStack(alignment: .leading, spacing: 8) {
                    LaterChip("Invoices")
                    LaterChip("Time Tracking")
                }
            }
        }
    }

    /// Log out and the version.
    private var foot: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { app.logOut() } label: { Label("Log out", systemImage: "rectangle.portrait.and.arrow.right") }
                .buttonStyle(.pill(.danger, fills: layout == .compact))
                .accessibilityIdentifier("logout")
            Text("Skyclerk \(AppConfig.version)").type(Typography.meta).foregroundStyle(Theme.ink2)
        }
    }

    /// Loads the user when the app has none yet, and for the owner the state of the subscription.
    private func load() async {
        didFail = false
        if app.user == nil {
            await app.refresh()
            didFail = app.user == nil && !Task.isCancelled
        }
        guard app.isAccountOwner else { return }
        await billing.load(app) { try await app.api.billing() }
    }
}

/// The signed-in person under the headline. With one account it also says who owns it, since no list of accounts does.
private struct MorePerson: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(app.user?.listName ?? "Loading…").type(Typography.name).foregroundStyle(Theme.heroInk).lineLimit(2)
                if !app.hasSeveralAccounts, app.isAccountOwner {
                    Text("Owner").type(Typography.label).foregroundStyle(Theme.heroInk2)
                }
            }
            Text(app.user?.email ?? app.session.email ?? "").type(Typography.body).foregroundStyle(Theme.heroInk2)
                .lineLimit(1).truncationMode(.middle).minimumScaleFactor(0.8)
        }
        .padding(.top, 10)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("person")
    }
}

/// The user's accounts, the open one highlighted and ticked. A tap on another one opens it, and the star at its end
/// moves it to the list of starred accounts above the others.
private struct MoreAccounts: View {
    /// The accounts in order, and the open one. The screen hands them in, because this list can miss a change made
    /// while another screen covers it, and would then keep the tick on the old account.
    var accounts: [Account]
    var openID: Int?
    @Environment(AppModel.self) private var app

    var body: some View {
        let starred = accounts.filter(\.isStarred), others = accounts.filter { !$0.isStarred }
        VStack(spacing: Metrics.sectionGap) {
            if !starred.isEmpty { group("Starred accounts", starred, isLast: others.isEmpty) }
            if !others.isEmpty { group(starred.isEmpty ? "Your accounts" : "Other accounts", others, isLast: true) }
        }
    }

    /// Some of the accounts under a heading. The last list also holds the way to add one.
    private func group(_ title: String, _ accounts: [Account], isLast: Bool) -> some View {
        RowGroup(title) {
            ForEach(accounts) { account in
                HStack(spacing: 0) {
                    opener(account)
                    StarKey(account.name, isOn: account.isStarred) { await app.toggleStar(accountID: account.id) }
                        .accessibilityIdentifier("star-\(account.id)")
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            if isLast, app.isAccountOwner { AddRow("Add account") { await app.addAccount() } }
        }
    }

    /// The part of a row that opens its account.
    private func opener(_ account: Account) -> some View {
        let isOpen = account.id == openID
        let role = account.ownerID == app.user?.id ? "Owner" : "Member"
        return Button { Task { await open(account) } } label: { row(account.name, role: role, isOpen: isOpen) }
            .buttonStyle(RowButtonStyle())
            .accessibilityLabel(isOpen ? "\(account.name), \(role), Open now" : "\(account.name), \(role)")
            .accessibilityHint(isOpen ? "" : "Switches to this account")
            .accessibilityAddTraits(isOpen ? .isSelected : [])
            .accessibilityIdentifier("account-\(account.id)")
    }

    /// One account with the user's part in it, and at the end either the tick or the word that says a tap switches.
    private func row(_ name: String, role: String, isOpen: Bool) -> some View {
        HStack(spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    title(name, isOpen: isOpen).lineLimit(1)
                    Text(role).type(Typography.label).foregroundStyle(Theme.ink2)
                }
                VStack(alignment: .leading, spacing: 4) {
                    title(name, isOpen: isOpen).lineLimit(2)
                    Text(role).type(Typography.label).foregroundStyle(Theme.ink2)
                }
            }
            Spacer(minLength: 0)
            if isOpen {
                HandNote("you’re here").lineLimit(1).fixedSize()
                PenSign(.tick, color: Theme.green)
            } else {
                PillFace(variant: .plain, size: .small, fills: false, isPressed: false) { Text("Switch") }.fixedSize()
            }
        }
        .padding(.vertical, 5)
        .frame(minHeight: 54)
        .contentShape(Rectangle())
    }

    /// The account's name, under the highlighter when it is the open one.
    private func title(_ name: String, isOpen: Bool) -> some View {
        Text(name).type(Typography.name).foregroundStyle(isOpen ? Theme.onSun : Theme.ink).multilineTextAlignment(.leading)
            .marked(isOn: isOpen, outset: 6)
    }

    /// Opens another account and says which one it is.
    private func open(_ account: Account) async {
        guard account.id != app.session.accountID else { return }
        Haptics.select()
        app.overlays.toast("\(account.name) is open.")
        await app.switchAccount(to: account.id)
    }
}
