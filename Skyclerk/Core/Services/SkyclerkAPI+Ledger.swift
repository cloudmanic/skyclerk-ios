//
// SkyclerkAPI+Ledger.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension SkyclerkAPI {
    /// Loads one page of the ledger. LedgerStore is the usual way in.
    func ledger(page: Int, kind: EntryKind?, search: String) async throws -> Page<LedgerEntry> {
        try await ledger(page: page, filter: LedgerFilter(kind: kind, search: search))
    }

    /// Loads one page of the entries that match a filter. LedgerStore is the usual way in.
    func ledger(page: Int, filter: LedgerFilter) async throws -> Page<LedgerEntry> {
        let answer = try await client.sendPage(.ledger(page: page, filter: filter, accountID: accountID()))
        return filter.wasIgnored(in: answer.items) ? Page(items: [], isLastPage: true, total: 0) : answer
    }

    /// Adds up the entries that match a filter. When none do, a search or label can give the totals of the whole ledger,
    /// so trust this only next to a page with entries, as LedgerStore does.
    func ledgerTotals(filter: LedgerFilter) async throws -> LedgerTotals {
        try await client.send(.ledgerTotals(filter: filter, accountID: accountID()))
    }

    /// Loads the years, labels and categories in use, with counts, for the filter lists.
    func ledgerSummary(kind: EntryKind?) async throws -> LedgerSummary {
        try await client.send(.ledgerSummary(kind: kind, accountID: accountID()))
    }

    /// Loads one entry with working file links.
    func ledgerEntry(id: Int) async throws -> LedgerEntry {
        try await client.send(.ledgerEntry(id: id, accountID: accountID()))
    }

    /// Saves a new entry. Call `AppModel.ledgerEntryCreated()` afterwards.
    @discardableResult
    func createLedgerEntry(_ request: LedgerEntryRequest) async throws -> LedgerEntry {
        let entry = try await client.send(.createLedgerEntry(request, accountID: accountID()))
        track(.ledgerCreate(entry.amount > 0 ? .income : .expense))
        return entry
    }

    /// Saves changes to an entry; start from `LedgerEntryRequest(editing:accountID:)`. Load the entry again afterwards,
    /// because the answer has no working file links.
    @discardableResult
    func updateLedgerEntry(_ request: LedgerEntryRequest) async throws -> LedgerEntry {
        let entry = try await client.send(.updateLedgerEntry(request, accountID: accountID()))
        track(.ledgerUpdate)
        return entry
    }

    /// Loads what happened to an entry, latest first.
    func ledgerHistory(id: Int) async throws -> [Activity] {
        try await client.send(.activities(ledgerID: id, accountID: accountID()))
    }

    /// Deletes several entries one by one, as the server has no call for more. Stops at the first failure, so reload
    /// the list either way.
    func deleteLedgerEntries(ids: [Int]) async throws {
        for id in ids { try await deleteLedgerEntry(id: id) }
    }

    /// Deletes an entry. Call `AppModel.ledgerEntryDeleted()` afterwards.
    func deleteLedgerEntry(id: Int) async throws {
        _ = try await client.send(.deleteLedgerEntry(id: id, accountID: accountID()))
        track(.ledgerDelete)
    }

    /// Loads this year's profit and loss.
    func profitAndLoss() async throws -> ProfitAndLoss {
        try await client.send(.profitAndLoss(accountID: accountID()))
    }

    /// Uploads a picture for a ledger entry.
    func uploadFile(_ image: UploadImage) async throws -> Attachment {
        try await client.send(.uploadFile(image, accountID: accountID()))
    }

    /// Uploads a file the user chose for a ledger entry. Send several one after the other.
    func uploadFile(_ file: UploadFile) async throws -> Attachment {
        let attachment = try await client.send(.uploadFile(file, accountID: accountID()))
        track(.fileUpload)
        return attachment
    }

    /// Counts the receipts sent this month. ReceiptStore keeps it too.
    func receiptUsage() async throws -> ReceiptUsage {
        try await client.send(.receiptUsage(accountID: accountID()))
    }

    /// Loads one page of receipts. ReceiptStore is the usual way in.
    func receipts(page: Int) async throws -> Page<Receipt> {
        try await client.sendPage(.receipts(page: page, accountID: accountID()))
    }

    /// Sends a receipt. `AppModel.submitReceipt(_:)` is the usual way in.
    @discardableResult
    func createReceipt(_ upload: ReceiptUpload) async throws -> Receipt {
        track(.receiptCreate)
        return try await client.send(.createReceipt(upload, accountID: accountID()))
    }
}
