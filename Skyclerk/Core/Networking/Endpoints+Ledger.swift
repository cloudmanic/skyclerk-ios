//
// Endpoints+Ledger.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension Endpoint where Response == [LedgerEntry] {
    /// One page of 25 entries, newest first.
    static func ledger(page: Int, kind: EntryKind?, search: String, accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/ledger", query: [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "type", value: kind?.rawValue ?? ""),
            URLQueryItem(name: "search", value: search),
        ])
    }
}

extension Endpoint where Response == LedgerEntry {
    /// Loads one entry with fresh file links, which expire after five minutes.
    static func ledgerEntry(id: Int, accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/ledger/\(id)")
    }

    /// Creates an entry.
    static func createLedgerEntry(_ request: LedgerEntryRequest, accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/ledger", body: .json(request))
    }
}

extension Endpoint where Response == EmptyResponse {
    /// Deletes an entry.
    static func deleteLedgerEntry(id: Int, accountID: Int) -> Endpoint {
        Endpoint(method: .delete, path: "/api/v3/\(accountID)/ledger/\(id)")
    }
}

extension Endpoint where Response == [Contact] {
    /// All contacts by name. 1000 is the most the picker shows.
    static func contacts(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/contacts", query: [URLQueryItem(name: "limit", value: "1000")])
    }
}

extension Endpoint where Response == [Category] {
    /// All categories by name, income and expense together.
    static func categories(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/categories")
    }
}

extension Endpoint where Response == [LedgerLabel] {
    /// All labels by name.
    static func labels(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/labels")
    }
}

extension Endpoint where Response == LedgerLabel {
    /// Creates a label.
    static func createLabel(name: String, accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/labels",
                 body: .json(LedgerLabel(id: 0, accountID: accountID, name: name)))
    }
}
