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
        try await client.sendPage(.ledger(page: page, kind: kind, search: search, accountID: accountID()))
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

    /// Deletes an entry. Call `AppModel.ledgerEntryDeleted()` afterwards.
    func deleteLedgerEntry(id: Int) async throws {
        _ = try await client.send(.deleteLedgerEntry(id: id, accountID: accountID()))
        track(.ledgerDelete)
    }

    /// Loads this year's profit and loss.
    func profitAndLoss() async throws -> ProfitAndLoss {
        try await client.send(.profitAndLoss(accountID: accountID()))
    }

    /// Loads all contacts for the picker.
    func contacts() async throws -> [Contact] {
        try await client.send(.contacts(accountID: accountID()))
    }

    /// Loads the categories of one kind for the picker.
    func categories(_ kind: EntryKind) async throws -> [Category] {
        try await client.send(.categories(accountID: accountID())).filter { $0.kind == kind }
    }

    /// Loads all labels.
    func labels() async throws -> [LedgerLabel] {
        try await client.send(.labels(accountID: accountID()))
    }

    /// Creates a label.
    func createLabel(name: String) async throws -> LedgerLabel {
        try await client.send(.createLabel(name: name, accountID: accountID()))
    }

    /// Uploads a picture for a ledger entry.
    func uploadFile(_ image: UploadImage) async throws -> Attachment {
        try await client.send(.uploadFile(image, accountID: accountID()))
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
