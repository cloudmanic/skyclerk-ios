//
// RequestTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The exact method, path, query, headers and body of every call.
struct RequestTests {
    private let client = APIClient(baseURL: AppConfig.productionURL, transport: StubTransport()) { nil }

    /// Builds the request for an endpoint with a token at hand.
    private func build<T>(_ endpoint: Endpoint<T>) throws -> URLRequest { try client.request(for: endpoint, token: "tok") }

    /// "GET /path?query" for a request.
    private func line(_ request: URLRequest) -> String {
        let url = request.url!
        return "\(request.httpMethod!) \(url.path())" + (url.query(percentEncoded: true).map { "?\($0)" } ?? "")
    }

    /// The JSON body as a dictionary.
    private func json(_ request: URLRequest) throws -> NSDictionary {
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        return try #require(JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? NSDictionary)
    }

    /// Calls without a body.
    @Test func simpleCalls() throws {
        #expect(line(try build(.me())) == "GET /oauth/me")
        #expect(line(try build(.registrationConfig())) == "GET /registration-config")
        #expect(line(try build(.ping(accountID: 7))) == "GET /api/v3/7/ping")
        #expect(line(try build(.account(accountID: 7))) == "GET /api/v3/7/account")
        #expect(line(try build(.billing(accountID: 7))) == "GET /api/v3/7/account/billing")
        #expect(line(try build(.profitAndLoss(accountID: 7))) == "GET /api/v3/7/reports/pnl-current-year")
        #expect(line(try build(.ledgerEntry(id: 4, accountID: 7))) == "GET /api/v3/7/ledger/4")
        #expect(line(try build(.deleteLedgerEntry(id: 4, accountID: 7))) == "DELETE /api/v3/7/ledger/4")
        #expect(line(try build(.contacts(accountID: 7))) == "GET /api/v3/7/contacts?limit=1000")
        #expect(line(try build(.categories(accountID: 7))) == "GET /api/v3/7/categories")
        #expect(line(try build(.labels(accountID: 7))) == "GET /api/v3/7/labels")
        #expect(line(try build(.receipts(page: 2, accountID: 7))) == "GET /api/v3/7/snapclerk?page=2&limit=25&order=SnapClerkId&sort=desc")
    }

    /// Filters are always sent, and special characters in a search survive the trip.
    @Test func ledgerQuery() throws {
        #expect(line(try build(.ledger(page: 1, kind: nil, search: "", accountID: 7))) == "GET /api/v3/7/ledger?page=1&type=&search=")
        #expect(line(try build(.ledger(page: 3, kind: .expense, search: "A&B + 50%é", accountID: 7)))
            == "GET /api/v3/7/ledger?page=3&type=expense&search=A%26B%20%2B%2050%25%C3%A9")
    }

    /// The token goes only to calls that need it.
    @Test func authorization() throws {
        #expect(try build(.me()).value(forHTTPHeaderField: "Authorization") == "Bearer tok")
        #expect(try build(.login(email: "a", password: "b", clientID: "c")).value(forHTTPHeaderField: "Authorization") == nil)
        #expect(try build(.registrationConfig()).value(forHTTPHeaderField: "Authorization") == nil)
    }

    /// Login and registration bodies.
    @Test func signIn() throws {
        let login = try build(.login(email: "a@b.co", password: "pw", clientID: "id"))
        #expect(line(login) == "POST /oauth/token")
        #expect(try json(login) == ["username": "a@b.co", "password": "pw", "client_id": "id", "grant_type": "password"])
        let register = try build(.register(RegisterRequest(first: "A", last: "B", email: "e", password: "p", clientID: "id", turnstileToken: "t")))
        #expect(line(register) == "POST /register")
        #expect(try json(register) == ["first": "A", "last": "B", "email": "e", "password": "p", "company": "", "client_id": "id", "token": "", "turnstile_token": "t"])
    }

    /// Profile, password, account and subscription bodies.
    @Test func settings() throws {
        let profile = try build(.updateProfile(ProfileRequest(firstName: "A", lastName: "B", email: "e"), accountID: 7))
        #expect(line(profile) == "PUT /api/v3/7/me")
        #expect(try json(profile) == ["first_name": "A", "last_name": "B", "email": "e"])
        let password = try build(.changePassword(PasswordRequest(current: "1", password: "2", confirm: "3"), accountID: 7))
        #expect(line(password) == "POST /api/v3/7/me/change-password")
        #expect(try json(password) == ["current": "1", "password": "2", "confirm": "3"])
        let account = try build(.updateAccount(Account(id: 7, ownerID: 3, name: "New"), accountID: 7))
        #expect(line(account) == "PUT /api/v3/7/account")
        #expect(try json(account) == ["id": 7, "owner_id": 3, "name": "New", "locale": "en-US", "currency": "USD", "starred": false])
        #expect(line(try build(.deleteAccount(accountID: 7))) == "POST /api/v3/7/account/delete")
        let plan = try build(.reportSubscription(.yearly, accountID: 7))
        #expect(line(plan) == "POST /api/v3/7/account/apple-in-app")
        #expect(try json(plan) == ["active": "yes", "plan": "Yearly"])
    }

    /// A new entry sends the whole contact and the stored category type.
    @Test func createEntry() throws {
        let entry = LedgerEntryRequest(
            accountID: 7, date: Date(timeIntervalSince1970: 1_700_000_000.123), amount: Decimal(string: "-12.34")!, note: "n",
            coordinate: Coordinate(latitude: 1.5, longitude: -2.5),
            contact: Contact(id: 5, name: "Co", firstName: "F", lastName: "L", email: "e"),
            category: Category(id: 6, name: "Cat", kind: .expense), labels: [LedgerLabel(id: 2, name: "Lab")], files: [Attachment(id: 9)])
        let request = try build(.createLedgerEntry(entry, accountID: 7))
        #expect(line(request) == "POST /api/v3/7/ledger")
        #expect(try json(request) == [
            "id": 0, "account_id": 7, "date": "2023-11-14T22:13:20.123Z", "amount": NSDecimalNumber(string: "-12.34"), "note": "n", "lat": 1.5, "lon": -2.5,
            "contact": ["id": 5, "account_id": 7, "name": "Co", "first_name": "F", "last_name": "L", "email": "e"],
            "category": ["id": 6, "account_id": 7, "name": "Cat", "type": "1"],
            "labels": [["id": 2, "account_id": 7, "name": "Lab"]], "files": [["id": 9]],
        ])
        let label = try build(.createLabel(name: "New", accountID: 7))
        #expect(line(label) == "POST /api/v3/7/labels")
        #expect(try json(label) == ["id": 0, "account_id": 7, "name": "New"])
    }

    /// Upload field names and order.
    @Test func uploads() throws {
        let image = UploadImage(jpeg: Data("JPEG".utf8), takenAt: Date(timeIntervalSince1970: 1.5))
        let file = try build(.uploadFile(image, accountID: 7))
        #expect(line(file) == "POST /api/v3/7/files")
        let text = String(decoding: file.httpBody!, as: UTF8.self)
        #expect(text.contains("name=\"file\"; filename=\"sc-mobile-1500.jpeg\"\r\nContent-Type: image/jpeg\r\n\r\nJPEG\r\n--"))
        let boundary = try #require(file.value(forHTTPHeaderField: "Content-Type")?.components(separatedBy: "boundary=").last)
        #expect(text.hasPrefix("--\(boundary)\r\n") && text.hasSuffix("--\(boundary)--\r\n"))

        let upload = ReceiptUpload(image: image, note: "Hi", category: "Meals", labels: ["A", "B"], coordinate: Coordinate(latitude: 1, longitude: 2))
        let receipt = try build(.createReceipt(upload, accountID: 7))
        #expect(line(receipt) == "POST /api/v3/7/snapclerk")
        let names = String(decoding: receipt.httpBody!, as: UTF8.self).matches(of: /form-data; name="(\w+)"/).map { String($0.1) }
        #expect(names == ["note", "labels", "category", "lat", "lon", "file"])
        #expect(String(decoding: receipt.httpBody!, as: UTF8.self).contains("name=\"labels\"\r\n\r\nA, B\r\n"))
    }

    /// The calls around signing in that need no token.
    @Test func helpBeforeSignIn() throws {
        let forgot = try build(.forgotPassword(email: "a@b.co"))
        #expect(line(forgot) == "POST /forgot-password" && forgot.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(try json(forgot) == ["email": "a@b.co"])
        let support = try build(.contactSupport(SupportRequest(fullName: "A B", email: "e", phone: "5", message: "m", turnstileToken: "t")))
        #expect(line(support) == "POST /support/contact-us" && support.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(try json(support) == ["fullName": "A B", "email": "e", "phone": "5", "message": "m", "turnstile_token": "t"])
        let invited = try build(.register(RegisterRequest(
            first: "A", last: "B", email: "e", password: "p", company: "Co", clientID: "id", token: "inv", turnstileToken: "t")))
        let body = try json(invited)
        #expect(body["company"] as? String == "Co" && body["token"] as? String == "inv")
    }

    /// Accounts, people and billing.
    @Test func accountAndUsers() throws {
        let created = try build(.createAccount(name: "Two", accountID: 7))
        #expect(line(created) == "POST /api/v3/7/account/new")
        #expect(try json(created) == ["name": "Two"])
        let star = try build(.starAccount(true, accountID: 8))
        #expect(line(star) == "PUT /api/v3/8/account/star")
        #expect(try json(star) == ["starred": true])
        #expect(line(try build(.clearAccount(accountID: 7))) == "POST /api/v3/7/account/clear")
        #expect(line(try build(.billingHistory(accountID: 7))) == "GET /api/v3/7/account/billing-history")
        #expect(line(try build(.users(accountID: 7))) == "GET /api/v3/7/users")
        #expect(line(try build(.invites(accountID: 7))) == "GET /api/v3/7/users/invite")
        let invite = try build(.inviteUser(InviteRequest(firstName: "A", lastName: "B", email: "e", message: "m"), accountID: 7))
        #expect(line(invite) == "POST /api/v3/7/users/invite")
        #expect(try json(invite) == ["first_name": "A", "last_name": "B", "email": "e", "message": "m"])
        #expect(line(try build(.removeUser(id: 4, accountID: 7))) == "DELETE /api/v3/7/users/4")
        #expect(line(try build(.removeInvite(id: 4, accountID: 7))) == "DELETE /api/v3/7/user-invite/4")
    }

    /// Every filter, for the list and the totals. A year ends with January 1 so December 31 is in it.
    @Test func ledgerFilters() throws {
        var filter = LedgerFilter(kind: .income, search: " Acme ", category: .init(id: 3, name: "Sales"), year: 2026)
        filter.toggle(.init(id: 5, name: "A"))
        filter.toggle(.init(id: 6, name: "B"))
        let query = "type=income&search=Acme&category_id=3&label_ids=5%2C6&start_date=2026-01-01&end_date=2027-01-01"
        #expect(line(try build(.ledger(page: 2, filter: filter, accountID: 7))) == "GET /api/v3/7/ledger?page=2&\(query)")
        #expect(line(try build(.ledgerTotals(filter: filter, accountID: 7))) == "GET /api/v3/7/ledger-pl-summary?\(query)")
        #expect(line(try build(.ledgerSummary(kind: .expense, accountID: 7))) == "GET /api/v3/7/ledger-summary?type=expense")
        #expect(line(try build(.ledgerSummary(kind: nil, accountID: 7))) == "GET /api/v3/7/ledger-summary?type=")
    }

    /// An update carries the id and who entered it, and keeps what was not changed.
    @Test func updateEntry() throws {
        let entry = try JSONCoding.decoder().decode(LedgerEntry.self, from: Data(Fixtures.ledger.utf8))
        let request = try build(.updateLedgerEntry(LedgerEntryRequest(editing: entry, accountID: 7), accountID: 7))
        #expect(line(request) == "PUT /api/v3/7/ledger/41")
        #expect(try json(request) == [
            "id": 41, "added_by_id": 3, "account_id": 7, "date": "2026-03-05T20:30:00.000Z", "amount": NSDecimalNumber(string: "-45.67"),
            "note": "Paper", "lat": 45.5, "lon": -122.6,
            "contact": ["id": 5, "account_id": 7, "name": "", "first_name": "Sam", "last_name": "Rivera", "email": "sam@example.com"],
            "category": ["id": 6, "account_id": 7, "name": "Supplies", "type": "1"],
            "labels": [["id": 2, "account_id": 7, "name": "Office"]], "files": [["id": 9]],
        ])
    }

    /// Contacts. A save always carries every field.
    @Test func contacts() throws {
        #expect(line(try build(.contacts(search: "Jo", page: 2, limit: 50, accountID: 7))) == "GET /api/v3/7/contacts?page=2&limit=50&search=Jo")
        #expect(line(try build(.contact(id: 4, accountID: 7))) == "GET /api/v3/7/contacts/4")
        #expect(line(try build(.deleteContact(id: 4, accountID: 7))) == "DELETE /api/v3/7/contacts/4")
        var contact = Contact(id: 4, name: "Co", firstName: "F", lastName: "L", email: "e")
        contact.phone = "1"
        contact.accountNumber = "N"
        #expect(line(try build(.createContact(contact, accountID: 7))) == "POST /api/v3/7/contacts")
        let update = try build(.updateContact(contact, accountID: 7))
        #expect(line(update) == "PUT /api/v3/7/contacts/4")
        #expect(try json(update) == [
            "id": 4, "account_id": 7, "name": "Co", "first_name": "F", "last_name": "L", "email": "e", "phone": "1", "fax": "", "website": "",
            "account_number": "N", "address": "", "city": "", "state": "", "zip": "", "country": "", "twitter": "", "facebook": "", "linkedin": "",
        ])
    }

    /// Category types are always "1" or "2".
    @Test func categoriesAndLabels() throws {
        let created = try build(.createCategory(name: "Cat", kind: .income, accountID: 7))
        #expect(line(created) == "POST /api/v3/7/categories")
        #expect(try json(created) == ["name": "Cat", "type": "2"])
        let renamed = try build(.updateCategory(Category(id: 4, name: "Dog", kind: .expense), accountID: 7))
        #expect(line(renamed) == "PUT /api/v3/7/categories/4")
        #expect(try json(renamed) == ["name": "Dog", "type": "1"])
        #expect(line(try build(.deleteCategory(id: 4, accountID: 7))) == "DELETE /api/v3/7/categories/4")
        let label = try build(.updateLabel(LedgerLabel(id: 4, accountID: 7, name: "Lab", count: 3), accountID: 7))
        #expect(line(label) == "PUT /api/v3/7/labels/4")
        #expect(try json(label) == ["id": 4, "account_id": 7, "name": "Lab"])
        #expect(line(try build(.deleteLabel(id: 4, accountID: 7))) == "DELETE /api/v3/7/labels/4")
    }

    /// Chosen files keep their name and type, and a quote in the name can not end it early.
    @Test func chosenFiles() throws {
        let pdf = try UploadFile(data: Data("%PDF-1.4".utf8), name: "My \"best\" bill.pdf")
        let request = try build(.uploadFile(pdf, accountID: 7))
        #expect(line(request) == "POST /api/v3/7/files")
        let part = "name=\"file\"; filename=\"My %22best%22 bill.pdf\"\r\nContent-Type: application/pdf\r\n\r\n%PDF-1.4\r\n--"
        #expect(String(decoding: request.httpBody!, as: UTF8.self).contains(part))
        let receipt = try build(.createReceipt(ReceiptUpload(file: pdf, note: "", category: "", labels: []), accountID: 7))
        #expect(String(decoding: receipt.httpBody!, as: UTF8.self).contains(part))
        #expect(line(try build(.receiptUsage(accountID: 7))) == "GET /api/v3/7/snapclerk/usage")
    }

    /// Reports are asked for by their first and last day, on the calendar of the time zone at hand.
    @Test func reports() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let end = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23)))
        let range = ReportRange.yearToDate(end, calendar: calendar)
        let pnl = try build(.profitAndLoss(range, by: .quarter, order: .descending, accountID: 7, calendar: calendar))
        #expect(line(pnl) == "GET /api/v3/7/reports/pnl?start=2026-01-01&end=2026-12-31&group=quarter&sort=desc")
        let paths = try NamedReport.allCases.map {
            line(try build(.report($0, range, order: .ascending, accountID: 7, calendar: calendar)))
        }
        #expect(paths == ["pnl-category", "pnl-label", "income-by-contact", "expenses-by-contact"]
            .map { "GET /api/v3/7/reports/\($0)?start=2026-01-01&end=2026-12-31&sort=asc" })
        let pdf = try build(.incomeStatementPDF(range, accountID: 7, calendar: calendar))
        #expect(line(pdf) == "GET /api/v3/7/reports/income-statement?start=2026-01-01&end=2026-12-31")
        #expect(pdf.value(forHTTPHeaderField: "Accept") == "application/pdf" && pnl.value(forHTTPHeaderField: "Accept") == "application/json")
    }

    /// The log of the account and of one entry.
    @Test func activities() throws {
        #expect(line(try build(.activities(page: 2, limit: 25, accountID: 7))) == "GET /api/v3/7/activities?page=2&limit=25")
        #expect(line(try build(.activities(ledgerID: 41, accountID: 7))) == "GET /api/v3/7/activities?ledger_id=41")
    }
}
