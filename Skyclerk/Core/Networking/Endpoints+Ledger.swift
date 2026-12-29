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
        ledger(page: page, filter: LedgerFilter(kind: kind, search: search), accountID: accountID)
    }

    /// One page of 25 entries that match a filter, newest first.
    static func ledger(page: Int, filter: LedgerFilter, accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/ledger", query: [URLQueryItem(name: "page", value: String(page))] + filter.query)
    }
}

extension Endpoint where Response == LedgerTotals {
    /// Adds up every entry that matches a filter.
    static func ledgerTotals(filter: LedgerFilter, accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/ledger-pl-summary", query: filter.query)
    }
}

extension Endpoint where Response == LedgerSummary {
    /// Lists the years, labels and categories in use, with counts. The server can only narrow them by the type of entry.
    static func ledgerSummary(kind: EntryKind?, accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/ledger-summary", query: [URLQueryItem(name: "type", value: kind?.rawValue ?? "")])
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

    /// Replaces an entry with the request, including its labels and files. The answer has no working links.
    static func updateLedgerEntry(_ request: LedgerEntryRequest, accountID: Int) -> Endpoint {
        Endpoint(method: .put, path: "/api/v3/\(accountID)/ledger/\(request.id)", body: .json(request))
    }
}

extension Endpoint where Response == EmptyResponse {
    /// Deletes an entry.
    static func deleteLedgerEntry(id: Int, accountID: Int) -> Endpoint {
        Endpoint(method: .delete, path: "/api/v3/\(accountID)/ledger/\(id)")
    }
}
