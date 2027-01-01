//
// Router.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Observation
import SwiftUI

/// The four places of the app. Add is a dot between them, not a place.
enum Place: String, CaseIterable, Sendable, Identifiable {
    case dashboard
    case ledger
    case snapClerk
    case more

    var id: String { rawValue }

    /// The name in the bottom bar and the sidebar.
    var title: String {
        switch self {
        case .dashboard: "Dashboard"
        case .ledger: "Ledger"
        case .snapClerk: "Snap!Clerk"
        case .more: "More"
        }
    }

    /// The word under the picture in the bottom bar, where the full name would be too wide.
    var shortTitle: String { self == .dashboard ? "Home" : title }

    /// The SF Symbol for the place where a row needs one.
    var icon: String {
        switch self {
        case .dashboard: "chart.bar.fill"
        case .ledger: "doc.text.fill"
        case .snapClerk: "camera.fill"
        case .more: "ellipsis"
        }
    }
}

/// A screen pushed on top of a place, or on top of the intro.
enum Route: Hashable, Sendable {
    case reports
    case incomeStatement
    case activity
    case entry(id: Int)
    case receipt(id: Int)
    case profile
    case password
    case accountSettings
    case users
    case contacts
    case contact(id: Int)
    case newContact
    case categoriesAndLabels
    case billing
    case support
    case paywall
    case login
    case register
    case forgotPassword

    /// The place a route belongs to when it is opened from outside, such as at launch.
    var place: Place {
        switch self {
        case .reports, .incomeStatement, .activity: .dashboard
        case .entry: .ledger
        case .receipt: .snapClerk
        default: .more
        }
    }

    /// Whether the route shows one entry or receipt, which exists in one account only.
    var isAccountItem: Bool {
        switch self {
        case .entry, .receipt: true
        default: false
        }
    }

    /// Whether the route belongs to the signed-out flow.
    var isSignedOut: Bool { [.login, .register, .forgotPassword].contains(self) }
}

/// What the entry editor is opened for.
enum EntryEditorMode: Hashable, Sendable {
    case add(EntryKind)
    case edit(id: Int)
}

/// A flow shown over the app until it is finished or closed.
enum Sheet: Hashable, Sendable, Identifiable {
    /// The three buttons behind the Add dot.
    case addChooser
    case entryEditor(EntryEditorMode)
    case snapReceipt
    /// Category, labels and year for the Ledger.
    case ledgerFilter

    var id: Self { self }
}

/// Which flow the app is in. Changing it replaces everything on screen.
enum RootFlow: Hashable, Sendable {
    case signedOut
    case home
    /// The paywall that cannot be left, shown when the server says payment is due.
    case paywall
}

/// Decides what is on screen: the flow, the place, each place's stack and the sheet.
@MainActor
@Observable
final class Router {
    private(set) var flow: RootFlow
    private(set) var place = Place.dashboard
    private(set) var sheet: Sheet?
    /// Each place keeps its own stack, so coming back to a place finds it as it was left.
    private var paths: [Place: [Route]] = [:]
    private var signedOutPath: [Route] = []

    /// Starts in a flow with nothing pushed.
    init(flow: RootFlow) { self.flow = flow }

    /// The screens pushed where the user is, last one on top.
    var path: [Route] { flow == .signedOut ? signedOutPath : paths[place] ?? [] }

    /// The screens pushed in one place.
    func path(for place: Place) -> [Route] { paths[place] ?? [] }

    /// Goes to a place. Choosing the place that is already open goes back to its first screen.
    func open(_ place: Place) {
        if place == self.place { paths[place] = [] }
        self.place = place
    }

    /// Shows a screen on top of the current one.
    func push(_ route: Route) {
        if flow == .signedOut { signedOutPath.append(route) } else { paths[place, default: []].append(route) }
    }

    /// Goes to a place and shows a screen there, on top of whatever that place had open.
    func push(_ route: Route, in place: Place) {
        self.place = place
        paths[place, default: []].append(route)
    }

    /// Goes back one screen. Does nothing on a first screen.
    func back() {
        if flow == .signedOut { _ = signedOutPath.popLast() } else { _ = paths[place]?.popLast() }
    }

    /// Goes back to the first screen of the current place or flow.
    func popToRoot() {
        if flow == .signedOut { signedOutPath = [] } else { paths[place] = [] }
    }

    /// Closes the entries and receipts that are open in any place, with everything on top of them. Another account does
    /// not have them, while a list or a report just loads again.
    func popAccountItems() {
        paths = paths.mapValues { path in Array(path.prefix { !$0.isAccountItem }) }
    }

    /// Takes every place back to its first screen.
    func popAllToRoot() { paths = [:] }

    /// Shows a sheet. A second one takes the first one's place.
    func present(_ sheet: Sheet) {
        Motion.animate(Motion.sheet) { self.sheet = sheet }
    }

    /// Closes the sheet.
    func dismissSheet() {
        Motion.animate(Motion.sheet) { sheet = nil }
    }

    /// Switches flow. `path` is what the signed-out flow has pushed. Signing in or out starts Home fresh on the
    /// Dashboard, while the forced paywall keeps what was open, so leaving it returns there.
    func show(_ newFlow: RootFlow, path: [Route] = []) {
        sheet = nil
        signedOutPath = newFlow == .signedOut ? path : []
        if newFlow == .signedOut || flow == .signedOut {
            paths = [:]
            place = .dashboard
        }
        guard newFlow != flow else { return }
        Motion.animate(Motion.sheet) { flow = newFlow }
    }

    /// Opens what a launch option or a link names: a place, a pushed screen or a sheet.
    func open(_ target: LaunchTarget) {
        switch target {
        case let .place(place): open(place)
        case let .route(route) where route.isSignedOut: if flow == .signedOut { signedOutPath = [route] }
        case let .route(route): push(route, in: route.place)
        case let .sheet(sheet): present(sheet)
        }
    }

    /// The stack binding for one place's NavigationStack.
    func binding(for place: Place) -> Binding<[Route]> {
        Binding { self.paths[place] ?? [] } set: { self.paths[place] = $0 }
    }

    /// The stack binding for the signed-out flow's NavigationStack.
    var signedOutBinding: Binding<[Route]> {
        Binding { self.signedOutPath } set: { self.signedOutPath = $0 }
    }
}
