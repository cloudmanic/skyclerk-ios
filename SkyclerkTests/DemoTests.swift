//
// DemoTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The sample data, read through the real API. Its sums have to agree with each other on every screen.
@MainActor
struct DemoTests {
    private let api: SkyclerkAPI

    /// Signs in to the first sample account.
    init() {
        let app = AppModel(transport: DemoTransport(), tokens: MemoryTokenStore(), defaults: Make.defaults(), tracker: RecordingTracker(),
                           location: LocationProvider(isEnabled: false))
        app.session.start(token: "demo", userID: 1, email: "demo@example.com", accountID: 1)
        api = app.api
    }

    /// Reads a day in UTC, as the sample entries are dated.
    private func day(_ text: String) -> Date { ServerDate.parse("\(text)T18:00:00Z")! }

    private var year: ReportRange { ReportRange(start: day("2026-01-01"), end: day("2026-12-31")) }

    /// The year's totals, by month, category and contact.
    @Test func sums() async throws {
        let totals = try await api.ledgerTotals(filter: LedgerFilter(year: 2026))
        #expect(totals == LedgerTotals(income: Decimal(string: "12851.6")!, expense: Decimal(string: "-10675.48")!, profit: Decimal(string: "2176.12")!))
        #expect(try await api.profitAndLoss().value == totals.profit)
        let months = try await api.profitAndLoss(year)
        #expect(months.count == 12 && months.map(\.profit).reduce(0, +) == totals.profit)
        #expect(months[0].profit == Decimal(string: "-412.3") && months[11].profit == Decimal(string: "1157.37"))
        #expect(try await api.profitAndLoss(year, by: .quarter).map(\.period) == ["2026-Q1", "2026-Q2", "2026-Q3", "2026-Q4"])
        let categories = try await api.report(.category, year)
        #expect(categories.map(\.amount).reduce(0, +) == totals.profit)
        #expect(categories.first { $0.name == "Sales" }?.amount == Decimal(string: "8075.5"))
        #expect(try await api.report(.incomeByContact, year).map(\.amount).reduce(0, +) == totals.income)
        #expect(try await api.report(.expensesByContact, year).map(\.amount).reduce(0, +) == totals.expense)
        #expect(try await !api.report(.label, year).isEmpty)
        #expect(try await api.incomeStatementPDF(year).starts(with: Data("%PDF".utf8)))
    }

    /// Lists fill more than one page and show every kind of detail.
    @Test func lists() async throws {
        let first = try await api.ledger(page: 1, filter: LedgerFilter())
        #expect(first.items.count == 25 && !first.isLastPage && first.items[0].contact.displayName == "Acme Design")
        #expect(first.items.contains { !$0.files.isEmpty } && first.items.contains { $0.coordinate != nil })
        let link = try #require(first.items.flatMap(\.files).first?.url)
        #expect(try !Data(contentsOf: link).isEmpty)
        #expect(try await api.activities().items.count == 25)
        #expect(try await !api.activities(page: 2).items.isEmpty)
        #expect(try await Set(api.receipts(page: 1).items.map(\.state)) == [.pending, .processed, .rejected])
        #expect(try await api.receiptUsage().count == 3)
        #expect(try await api.contacts(search: "patel").items.map(\.displayName) == ["Priya Patel"])
        #expect(try await api.users().count == 2)
        #expect(try await api.invites().count == 1)
        #expect(try await !api.billingHistory().isEmpty)
        #expect(try await api.me().accounts.map(\.name) == ["Juniper Studio", "Side Project"])
        #expect(try await api.ledgerSummary(kind: nil).years.map(\.year) == [2026])
        #expect(try await api.categories().contains { $0.count > 0 })
        #expect(try await api.labels().contains { $0.count == 0 })
    }

    /// A star is kept with its account.
    @Test func stars() async throws {
        #expect(try await api.starAccount(id: 2, isStarred: true).isStarred)
        #expect(try await api.me().accounts.map(\.isStarred) == [false, true])
        #expect(try await !api.starAccount(id: 2, isStarred: false).isStarred)
    }

    /// Entries can be created, changed and deleted, and the log follows.
    @Test func entryChanges() async throws {
        let saved = try await api.createLedgerEntry(LedgerEntryRequest(
            accountID: 1, date: day("2026-12-23"), amount: Decimal(string: "-9.99")!, note: "", coordinate: nil,
            contact: Contact(id: 0, name: "New Shop"), category: Category(id: 0, name: "Meals", kind: .expense), labels: [], files: []))
        var change = LedgerEntryRequest(editing: saved, accountID: 1)
        change.note = "Snacks"
        change.labels = try await [#require(api.labels().first)]
        change.files = [try await api.uploadFile(UploadFile(data: Data("%PDF-1.4".utf8), name: "Bill.pdf"))]
        try await api.updateLedgerEntry(change)
        let loaded = try await api.ledgerEntry(id: saved.id)
        #expect(loaded.note == "Snacks" && loaded.labels.count == 1 && loaded.files.map(\.name) == ["bill.pdf"] && loaded.amount == saved.amount)
        try await api.deleteLedgerEntry(id: saved.id)
        #expect(try await api.ledgerHistory(id: saved.id).map(\.change) == [.deleted, .updated, .created])
        await #expect(throws: APIError.self) { try await api.ledgerEntry(id: saved.id) }
    }

    /// Lists can be edited, and what is in use is protected as on the server.
    @Test func listChanges() async throws {
        var contact = try await api.createContact(Contact(id: 0, name: "Fresh Co"))
        contact.phone = "555-0100"
        #expect(try await api.updateContact(contact).phone == "555-0100")
        try await api.deleteContact(id: contact.id)
        let rent = try #require(await api.categories().first { $0.name == "Rent" })
        await #expect(throws: APIError.self) { try await api.deleteCategory(id: rent.id) }
        #expect(try await api.renameCategory(rent, to: "Studio Rent").kind == .expense)
        await #expect(throws: APIError.self) { try await api.createCategory(name: "Meals", kind: .expense) }
        let label = try await api.createLabel(name: "Fresh")
        #expect(try await api.renameLabel(label, to: "Fresher").name == "Fresher")
        try await api.deleteLabel(id: label.id)
        #expect(try await !api.labels().contains { $0.id == label.id })
    }

    /// A receipt keeps its fields, and a PDF is as good as a photo.
    @Test func receiptUpload() async throws {
        let file = try UploadFile(data: Data("%PDF-1.4".utf8), name: "r.pdf")
        let receipt = try await api.createReceipt(ReceiptUpload(
            file: file, note: "Hi", category: "Meals", labels: ["A", "B"], coordinate: Coordinate(latitude: 1, longitude: 2)))
        #expect(receipt.state == .pending && receipt.note == "Hi" && receipt.labels == ["A", "B"] && receipt.file.isPDF)
        #expect(receipt.coordinate == Coordinate(latitude: 1, longitude: 2))
        #expect(try await api.receiptUsage().count == 4)
    }

    /// The account, its users and the calls outside of it.
    @Test func accountChanges() async throws {
        let account = try await api.updateAccount {
            $0.currency = "EUR"
            $0.locale = "en-DE"
        }
        #expect(account.name == "Juniper Studio" && account.currency == "EUR")
        try await api.inviteUser(firstName: "A", lastName: "B", email: "a@example.com")
        try await api.removeInvite(id: 1)
        #expect(try await api.invites().map(\.email) == ["a@example.com"])
        try await api.removeUser(id: 2)
        #expect(try await api.users().map(\.id) == [1])
        #expect(try await api.createAccount(name: "Third").id == 3)
        try await api.clearAccount()
        #expect(try await api.ledger(page: 1, filter: LedgerFilter()).items.isEmpty)
        #expect(try await !api.categories().isEmpty)
        #expect(try await api.deleteAccount().map(\.id) == [2, 3])
        try await api.forgotPassword(email: "demo@example.com")
        try await api.contactSupport(name: "A", email: "a@example.com", message: "Hi", turnstileToken: "t")
        #expect(try await api.register(firstName: "A", lastName: "B", email: "e", password: "p", turnstileToken: "t").userID == 1)
    }
}
