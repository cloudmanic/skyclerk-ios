//
// AppModelTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The actions that touch several screens.
@MainActor
struct AppModelTests {
    /// Login stores the first account and opens Home.
    @Test func login() async throws {
        let tracker = RecordingTracker()
        let app = Make.app(Make.server(), tracker: tracker, signedIn: false)
        #expect(app.router.flow == .signedOut)
        try await app.logIn(email: "a@b.co", password: "pw")
        #expect(app.router.flow == .home && app.session.accountID == 7 && app.session.token == "new")
        #expect(await Make.eventually { app.ledger.hasLoaded && app.receipts.hasLoaded })
        #expect(app.router.place == .dashboard && app.ledger.profitAndLoss.year == 2026)
        #expect(tracker.events.contains("identify 3"))
    }

    /// If the accounts cannot be loaded, the user is not left half signed in.
    @Test func failedLoginLeavesNothing() async {
        let transport = StubTransport { request in
            request.url!.path() == "/oauth/token" ? .init(body: #"{"access_token":"new","user_id":3}"#) : .init(status: 500)
        }
        let app = Make.app(transport, signedIn: false)
        await #expect(throws: APIError.self) { try await app.logIn(email: "a", password: "b") }
        #expect(!app.session.isSignedIn && app.router.flow == .signedOut)
    }

    /// Registration uses the account the server returns.
    @Test func register() async throws {
        let app = Make.app(Make.server(), signedIn: false)
        try await app.register(firstName: "Jane", lastName: "Doe", email: "e", password: "p", turnstileToken: "t")
        #expect(app.session.accountID == 9 && app.router.flow == .home)
    }

    /// The login and register screens clear a leftover session, but not the one they just started.
    @Test func forgetSession() async throws {
        let app = Make.app(Make.server(), signedIn: false)
        app.session.start(token: "old", userID: 1, email: "e", accountID: 1)
        app.forgetSession()
        #expect(!app.session.isSignedIn)
        try await app.register(firstName: "Jane", lastName: "Doe", email: "e", password: "p", turnstileToken: "t")
        app.forgetSession()
        #expect(app.session.isSignedIn && app.router.flow == .home)
    }

    /// Logging out shows the intro; an expired session shows the login screen.
    @Test func signOut() {
        let app = Make.app(Make.server())
        app.logOut()
        #expect(app.router.flow == .signedOut && app.router.path.isEmpty && !app.session.isSignedIn)
        let other = Make.app(Make.server())
        other.sessionExpired()
        #expect(other.router.path == [.login])
    }

    /// Each ping answer, and that the paywall is not interrupted.
    @Test func pingVerdicts() async {
        let app = Make.app(StubTransport(body: #"{"payment_processor":"None","status":"Expired"}"#))
        app.handle(.ok)
        #expect(app.router.flow == .home)
        app.handle(.paymentRequired)
        #expect(await Make.eventually { app.router.flow == .paywall })
        app.handle(.signedOut)
        #expect(app.router.flow == .paywall && app.session.isSignedIn)
    }

    /// Someone who pays another way could never leave the paywall, so they stay on Home.
    @Test(arguments: ["Stripe", "Apple In-App"]) func paywallSparesOtherProcessors(processor: String) async {
        let transport = StubTransport(body: #"{"payment_processor":"\#(processor)","status":"Delinquent"}"#)
        let app = Make.app(transport)
        app.handle(.paymentRequired)
        #expect(await Make.eventually { !transport.requests.isEmpty })
        try? await Task.sleep(for: .milliseconds(50))
        #expect(app.router.flow == .home)
    }

    /// Saving an entry closes the editor, clears the ledger's filter and says so.
    @Test func entryCreated() {
        let app = Make.app(Make.server())
        app.ledger.setQuery(kind: .income, search: "x")
        app.addEntry(.expense)
        #expect(app.router.sheet == .entryEditor(.add(.expense)) && app.draft.kind == .expense)
        app.entryCreated()
        #expect(app.router.sheet == nil && app.ledger.kind == nil && app.ledger.search.isEmpty)
        #expect(app.overlays.toast?.text == "Your ledger entry has been saved.")
    }

    /// An update keeps the filter; a delete also leaves the entry's screen.
    @Test func entryUpdatedAndDeleted() {
        let app = Make.app(Make.server())
        app.ledger.setQuery(kind: .income, search: "x")
        app.router.push(.entry(id: 5), in: .ledger)
        app.editEntry(id: 5)
        #expect(app.router.sheet == .entryEditor(.edit(id: 5)))
        app.entryUpdated()
        #expect(app.router.sheet == nil && app.router.path == [.entry(id: 5)] && app.ledger.kind == .income)
        #expect(app.overlays.toast?.text == "Your ledger entry has been updated.")
        app.entryDeleted()
        #expect(app.router.path.isEmpty && app.overlays.toast?.text == "Your ledger entry has been deleted.")
    }

    /// The Add key and its three choices each open their sheet.
    @Test func addSheets() {
        let app = Make.app(Make.server())
        app.openAddChooser()
        #expect(app.router.sheet == .addChooser)
        app.snapReceipt()
        #expect(app.router.sheet == .snapReceipt)
        app.addEntry(.income)
        #expect(app.router.sheet == .entryEditor(.add(.income)) && app.draft.kind == .income)
    }

    /// Sending a receipt closes the sheet and shows Snap!Clerk while it uploads.
    @Test func submitReceipt() {
        let app = Make.app(Make.server())
        app.snapReceipt()
        app.submitReceipt(ReceiptUpload(image: UploadImage(jpeg: Data()), note: "", category: "", labels: []))
        #expect(app.router.sheet == nil && app.router.place == .snapClerk)
        #expect(app.overlays.toast?.text == "Uploading receipt... (You can close the app)")
    }

    /// The paywall that was pushed is left by going back; the forced one by returning to the app.
    @Test func leavePaywall() {
        let app = Make.app(Make.server())
        app.router.push(.paywall, in: .more)
        app.leavePaywall()
        #expect(app.router.flow == .home && app.router.path.isEmpty)
        app.router.show(.paywall)
        app.leavePaywall()
        #expect(app.router.flow == .home)
    }

    /// Switching accounts never leaves the old rows or an open entry behind.
    @Test func switchAccount() async {
        let transport = Make.server()
        let app = Make.app(transport)
        await app.refresh()
        app.router.push(.entry(id: 1), in: .ledger)
        await app.switchAccount(to: 8)
        #expect(app.router.path(for: .ledger).isEmpty)
        #expect(app.activeAccount?.name == "Second" && app.ledger.entries.count == 1)
        #expect(transport.requests.last { $0.url!.path().hasSuffix("/ledger") }?.url?.path() == "/api/v3/8/ledger")
    }

    /// A failed receipt upload removes its row and says why.
    @Test func receiptFailure() async {
        let transport = StubTransport { request in
            request.httpMethod == "POST" ? .init(status: 400, body: #"{"errors":{"file":"Too big."}}"#) : .init(body: "[]")
        }
        let app = Make.app(transport)
        app.submitReceipt(ReceiptUpload(image: UploadImage(jpeg: Data()), note: "", category: "Meals", labels: []))
        #expect(await Make.eventually { !app.overlays.items.isEmpty })
        #expect(app.receipts.receipts.isEmpty)
        guard case let .alert(alert) = app.overlays.items.first?.layer else { return #expect(Bool(false)) }
        #expect(alert.message == "Too big.")
        alert.close(0)
    }
}
