//
// HomeUITestCase.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Steps the Home tests share.
class HomeUITestCase: SkyclerkUITestCase {
    /// Makes a user on the local server. Skips on sample data, which cannot be prepared.
    func newUser() async throws -> LocalUser {
        let values = ProcessInfo.processInfo.environment
        guard usesServer, let server = values["SKYCLERK_SERVER_URL"].flatMap(URL.init(string:)) else {
            throw XCTSkip("Needs SERVER=local.")
        }
        return try await LocalUser.register(on: server, clientID: values["SKYCLERK_CLIENT_ID"] ?? "",
                                            turnstileToken: values["SKYCLERK_TURNSTILE_TOKEN"] ?? "")
    }

    /// Opens Home as this user.
    func openHome(as user: LocalUser, extra: [String: String] = [:]) throws {
        let login = ["SKYCLERK_EMAIL": user.email, "SKYCLERK_PASSWORD": user.password]
        try launch(signedIn: false, extra: login.merging(extra) { $1 })
        waitFor(element("tab-Ledger"))
    }

    /// The ledger rows that exist right now, by identifier. Rows far off screen are not built.
    var rowIdentifiers: [String] {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'ledger-'")).allElementsBoundByIndex.map(\.identifier)
    }

    /// Text shown on a ledger row.
    func row(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'ledger-' AND label CONTAINS %@", text)).firstMatch
    }

    /// Scrolls to the end of the list, tapping "Load More..." whenever it shows, and returns every row passed.
    func collectAllRows() -> [String] {
        var seen: [String] = []
        var stillFor = 0
        while stillFor < 2 {
            let before = seen.count
            for id in rowIdentifiers where !seen.contains(id) { seen.append(id) }
            stillFor = seen.count == before ? stillFor + 1 : 0
            let more = element("load-more")
            if more.exists, more.isHittable {
                more.tap()
                XCTAssertTrue(more.waitForNonExistence(timeout: 5) || seen.count > 25)
                stillFor = 0
            }
            app.swipeUp(velocity: .slow)
        }
        return seen
    }

    /// Drags the list down from its top by a share of the screen, holding before letting go.
    func pullDown(by share: Double = 0.4, hold: TimeInterval = 0.1) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4 + share)),
                    withVelocity: .default, thenHoldForDuration: hold)
    }

    /// The profit and loss total on screen.
    var profitTotal: String { element("profit-total").label }

    /// Waits until a condition holds.
    func eventually(_ what: String, timeout: TimeInterval = 8, _ condition: () -> Bool) {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if condition() { return }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        XCTFail("Timed out: \(what)")
    }
}
