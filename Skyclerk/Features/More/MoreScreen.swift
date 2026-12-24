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
        Screen("More", width: .wide) {
            if app.user == nil, didFail {
                ErrorState("We could not load your account. Please check your connection and try again.") { Task { await load() } }
            }
            Columns {
                VStack(spacing: 14) {
                    MorePersonCard()
                    if app.hasSeveralAccounts { MoreAccountsCard(openID: app.session.accountID) }
                    you
                    if layout != .compact { help }
                }
                VStack(spacing: 14) {
                    business
                    books
                    if layout == .compact { help }
                    foot
                }
            }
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

    /// Log out and the version.
    private var foot: some View {
        VStack(spacing: 10) {
            Button { app.logOut() } label: { Label("Log out", systemImage: "rectangle.portrait.and.arrow.right") }
                .buttonStyle(.pill(.plain, fills: true))
                .accessibilityIdentifier("logout")
            Text("Skyclerk \(AppConfig.version)").type(Typography.meta).foregroundStyle(Theme.ink2)
        }
        .padding(.top, 6)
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

/// The signed-in person on the dark card, with the business when there is only one.
private struct MorePersonCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        TillCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    Avatar(name: app.user?.listName ?? app.session.email ?? "", size: .large)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(app.user?.listName ?? "Loading…").type(Typography.cardTitle).lineLimit(2)
                        Text(app.user?.email ?? app.session.email ?? "").type(Typography.small).foregroundStyle(Theme.sky)
                            .lineLimit(1).truncationMode(.middle)
                    }
                    .minimumScaleFactor(0.8)
                }
                if !app.hasSeveralAccounts, let account = app.activeAccount {
                    HStack(alignment: .center, spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            SectionLabel("Business")
                            Text(account.name).type(Typography.name).lineLimit(2)
                        }
                        Spacer(minLength: 8)
                        if app.isAccountOwner { PenWord("Owner", .green) }
                    }
                    .padding(.top, 12)
                    .overlay(alignment: .top) { RowRule() }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("person")
    }
}

/// The user's accounts, the open one ticked. A tap opens another one.
private struct MoreAccountsCard: View {
    /// The open account. The screen hands it in, because this card can miss a change made while another screen
    /// covers it, and would then keep the tick on the old account.
    var openID: Int?
    @Environment(AppModel.self) private var app

    var body: some View {
        RowGroup("Your accounts", tone: .current) {
            ForEach(app.accounts) { account in
                let isOpen = account.id == openID
                Button { Task { await open(account) } } label: {
                    ListRow(account.name, subtitle: isOpen ? "Open now" : nil) {
                        CheckMark(isOn: isOpen, isRound: true).frame(width: 38)
                    } trailing: {
                        if account.ownerID == app.user?.id { PenWord("Owner", .green) }
                    }
                }
                .buttonStyle(RowButtonStyle())
                .accessibilityAddTraits(isOpen ? .isSelected : [])
                .accessibilityIdentifier("account-\(account.id)")
            }
            if app.isAccountOwner { AddRow("Add account") { await app.addAccount() } }
        }
    }

    /// Opens another account and says which one it is.
    private func open(_ account: Account) async {
        guard account.id != app.session.accountID else { return }
        Haptics.select()
        app.overlays.toast("\(account.name) is open.")
        await app.switchAccount(to: account.id)
    }
}
