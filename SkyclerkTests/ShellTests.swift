//
// ShellTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The router, the layout classes and the names `SKYCLERK_SCREEN` takes.
@MainActor
struct ShellTests {
    /// The two thresholds, on both sides, with the window sizes the app is checked on.
    @Test func layoutClassThresholds() {
        #expect([320, 402, 466, 599.9].map { LayoutClass(width: $0) } == [.compact, .compact, .compact, .compact])
        #expect([600, 626, 834, 899.9].map { LayoutClass(width: $0) } == [.medium, .medium, .medium, .medium])
        #expect([900, 1194, 1366].map { LayoutClass(width: $0) } == [.wide, .wide, .wide])
        #expect(LayoutClass.allCases.map(\.usesSidebar) == [false, false, true])
        #expect(LayoutClass.allCases.map(\.columns) == [1, 2, 2])
    }

    /// Each place keeps its own stack, and choosing the open place again returns to its first screen.
    @Test func placesKeepTheirStacks() {
        let router = Router(flow: .home)
        #expect(router.place == .dashboard && router.path.isEmpty)
        router.push(.reports)
        router.open(.more)
        router.push(.contacts)
        router.push(.contact(id: 4))
        #expect(router.path == [.contacts, .contact(id: 4)] && router.path(for: .dashboard) == [.reports])
        router.open(.dashboard)
        #expect(router.path == [.reports])
        router.open(.dashboard)
        #expect(router.path.isEmpty && router.path(for: .more) == [.contacts, .contact(id: 4)])
    }

    /// Back takes one screen off, and is harmless on a first screen.
    @Test func backAndPopToRoot() {
        let router = Router(flow: .home)
        router.back()
        router.push(.users, in: .more)
        router.push(.profile)
        router.back()
        #expect(router.place == .more && router.path == [.users])
        router.push(.billing)
        router.popToRoot()
        #expect(router.path.isEmpty)
    }

    /// Entries and receipts close with whatever is on top of them, in every place. Lists and reports stay.
    @Test func popAccountItems() {
        let router = Router(flow: .home)
        router.push(.activity)
        router.push(.entry(id: 3))
        router.push(.reports)
        router.push(.receipt(id: 5), in: .snapClerk)
        router.push(.contacts, in: .more)
        router.popAccountItems()
        #expect(router.path(for: .dashboard) == [.activity] && router.path(for: .snapClerk).isEmpty)
        #expect(router.place == .more && router.path == [.contacts])
    }

    /// One sheet at a time, and a change of flow closes it.
    @Test func sheets() {
        let router = Router(flow: .home)
        router.present(.addChooser)
        router.present(.entryEditor(.add(.income)))
        #expect(router.sheet == .entryEditor(.add(.income)))
        router.dismissSheet()
        #expect(router.sheet == nil)
        router.present(.snapReceipt)
        router.show(.signedOut)
        #expect(router.sheet == nil && router.flow == .signedOut)
    }

    /// The signed-out flow has its own stack, and signing in starts Home fresh on the Dashboard.
    @Test func flows() {
        let router = Router(flow: .signedOut)
        router.push(.login)
        router.push(.forgotPassword)
        router.back()
        #expect(router.path == [.login])
        router.show(.home)
        #expect(router.flow == .home && router.path.isEmpty && router.place == .dashboard)
        router.push(.billing, in: .more)
        router.show(.signedOut, path: [.login])
        #expect(router.path == [.login])
        router.show(.home)
        #expect(router.place == .dashboard && router.path(for: .more).isEmpty)
    }

    /// The forced paywall keeps what was open underneath, so leaving it returns there.
    @Test func paywallKeepsThePlace() {
        let router = Router(flow: .home)
        router.push(.contacts, in: .more)
        router.show(.paywall)
        router.show(.home)
        #expect(router.place == .more && router.path == [.contacts])
    }

    /// Every fixed name `SKYCLERK_SCREEN` takes.
    @Test func launchNames() {
        let expected: [String: LaunchTarget] = [
            "dashboard": .place(.dashboard), "ledger": .place(.ledger), "snapclerk": .place(.snapClerk), "more": .place(.more),
            "reports": .route(.reports), "income-statement": .route(.incomeStatement), "activity": .route(.activity),
            "add": .sheet(.addChooser), "add-income": .sheet(.entryEditor(.add(.income))),
            "add-expense": .sheet(.entryEditor(.add(.expense))), "snap-receipt": .sheet(.snapReceipt),
            "ledger-filter": .sheet(.ledgerFilter),
            "profile": .route(.profile), "password": .route(.password), "account": .route(.accountSettings),
            "users": .route(.users), "contacts": .route(.contacts), "contact/new": .route(.newContact),
            "categories": .route(.categoriesAndLabels), "billing": .route(.billing), "support": .route(.support),
            "login": .route(.login), "register": .route(.register), "forgot-password": .route(.forgotPassword),
            "paywall": .route(.paywall),
        ]
        for (name, target) in expected { #expect(LaunchTarget(name: name) == target, "\(name)") }
    }

    /// Names with a number in them, and names that mean nothing.
    @Test func launchNamesWithNumbers() {
        #expect(LaunchTarget(name: "entry/12") == .route(.entry(id: 12)))
        #expect(LaunchTarget(name: "edit/12") == .sheet(.entryEditor(.edit(id: 12))))
        #expect(LaunchTarget(name: "receipt/7") == .route(.receipt(id: 7)))
        #expect(LaunchTarget(name: "contact/3") == .route(.contact(id: 3)))
        for name in ["", "home", "entry", "entry/", "entry/x", "ledger/1", "Dashboard"] { #expect(LaunchTarget(name: name) == nil, "\(name)") }
        #expect(LaunchTarget(name: "login")?.isSignedOut == true && LaunchTarget(name: "paywall")?.isSignedOut == false)
    }

    /// A launch target lands in the place it belongs to.
    @Test func openingLaunchTargets() {
        let router = Router(flow: .home)
        router.open(LaunchTarget.route(.entry(id: 5)))
        #expect(router.place == .ledger && router.path == [.entry(id: 5)])
        router.open(LaunchTarget.route(.reports))
        #expect(router.place == .dashboard && router.path == [.reports])
        router.open(LaunchTarget.place(.snapClerk))
        #expect(router.place == .snapClerk)
        router.open(LaunchTarget.sheet(.addChooser))
        #expect(router.sheet == .addChooser)
        router.open(LaunchTarget.route(.login))
        #expect(router.path.isEmpty)
        let signedOut = Router(flow: .signedOut)
        signedOut.open(LaunchTarget.route(.register))
        #expect(signedOut.path == [.register])
    }

    /// A name's initials and colour never change between launches, so a contact always looks the same.
    @Test func avatars() {
        #expect(Avatar.initials(of: "Acme Design") == "AD" && Avatar.initials(of: "bluebird") == "B")
        #expect(Avatar.initials(of: "  ").isEmpty && Avatar.initials(of: "Jean-Luc Picard Jr") == "JL")
        #expect(Avatar.colorIndex(for: "Acme Design") == Avatar.colorIndex(for: "Acme Design"))
        #expect((0..<Theme.avatarColors.count).contains(Avatar.colorIndex(for: "Cascade Hosting")))
    }

    /// Money is shown with a true minus sign, and with a plus only where income is told apart.
    @Test func moneyText() {
        #expect(MoneyText.text(-14.75) == "\u{2212}$14.75")
        #expect(MoneyText.text(420) == "+$420.00")
        #expect(MoneyText.text(420, sign: .negative) == "$420.00")
        #expect(MoneyText.text(-420, sign: .none) == "$420.00")
    }
}
