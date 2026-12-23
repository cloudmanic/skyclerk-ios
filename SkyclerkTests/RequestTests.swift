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
        #expect(line(try build(.receipts(page: 2, accountID: 7))) == "GET /api/v3/7/snapclerk?page=2&order=SnapClerkId&sort=desc")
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
        #expect(try json(register) == ["first": "A", "last": "B", "email": "e", "password": "p", "client_id": "id", "token": "", "turnstile_token": "t"])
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
        #expect(try json(account) == ["id": 7, "owner_id": 3, "name": "New", "locale": "en-US", "currency": "USD"])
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
}
