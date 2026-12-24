//
// EntryScreenTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The small decisions behind the entry, label and receipt forms.
@MainActor
struct EntryScreenTests {
    /// Ticking works on a copy, by id, and never lists a label twice.
    @Test func labelSelection() {
        let draft = EntryDraft(kind: .income)
        draft.labels = [LedgerLabel(id: 1, name: "One")]
        var selection = LabelSelection(labels: draft.labels)
        selection.add(LedgerLabel(id: 1, name: "One"))
        selection.toggle(LedgerLabel(id: 2, name: "Two"))
        #expect(selection.labels.map(\.id) == [1, 2])
        selection.toggle(LedgerLabel(id: 1, name: "Renamed"))
        #expect(selection.labels.map(\.id) == [2])
        #expect(draft.labels.map(\.id) == [1])
    }

    /// A picked contact is sent in full and an expense category with its stored type.
    @Test func pickedValuesInRequest() throws {
        let draft = EntryDraft(kind: .expense)
        draft.pick(Contact(id: 5, name: "", firstName: "Sam", lastName: "Rivera", email: "sam@example.com"))
        draft.pick(Category(id: 6, name: "Meals", kind: .expense))
        draft.amountText = "14.75"
        draft.files = [Attachment(id: 9), Attachment(id: 10)]
        let data = try JSONEncoder().encode(draft.request(accountID: 7, locale: Locale(identifier: "en_US")))
        let body = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(body["contact"] as? NSDictionary == ["id": 5, "account_id": 7, "name": "", "first_name": "Sam", "last_name": "Rivera", "email": "sam@example.com"])
        #expect(body["category"] as? NSDictionary == ["id": 6, "account_id": 7, "name": "Meals", "type": "1"])
        #expect(body["amount"] as? Double == -14.75)
        #expect(body["files"] as? [NSDictionary] == [["id": 9], ["id": 10]])
    }

    /// A receipt needs a photo; everything else is optional.
    @Test func receiptForm() throws {
        var form = ReceiptForm()
        form.labels = ["A", "B"]
        form.note = "Hi"
        #expect(form.upload == nil && form.labelText == "A, B")
        form.image = UploadImage(jpeg: Data("JPEG".utf8), takenAt: Date(timeIntervalSince1970: 1))
        let upload = try #require(form.upload)
        #expect(upload.labels == ["A", "B"] && upload.note == "Hi" && upload.category.isEmpty && upload.coordinate == nil)
    }
}
