//
// EntryScreenTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The small decisions behind the entry, label and receipt screens.
@MainActor
struct EntryScreenTests {
    /// Three files are shown like four, which the hybrid forgot.
    @Test func thumbnailSizes() {
        #expect([1, 2, 3, 4, 9].map(AttachmentsCard.thumbnailSize) == [100, 75, 50, 50, 50])
    }

    /// File links are renewed well before the server's five minutes are over.
    @Test func staleLinks() {
        let loaded = Date(timeIntervalSince1970: 1_000_000)
        #expect(!AttachmentLinks.areStale(loadedAt: loaded, now: loaded + 200))
        #expect(AttachmentLinks.areStale(loadedAt: loaded, now: loaded + 270))
    }

    /// The map covers what Google's zoom level 14 covers, which shrinks away from the equator.
    @Test func mapArea() {
        let equator = EntryMapCard.region(around: Coordinate(latitude: 0, longitude: 10))
        let portland = EntryMapCard.region(around: Coordinate(latitude: 45.5231, longitude: -122.6765))
        #expect(abs(equator.span.latitudeDelta - 0.0173) < 0.0005)
        #expect(abs(portland.span.latitudeDelta - 0.0121) < 0.0005)
        #expect(portland.center.longitude == -122.6765)
    }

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

    /// Deleting an entry and sending a receipt both lead back to Home with a toast.
    @Test func toasts() {
        let app = Make.app(Make.server())
        app.router.push(.ledgerDetail(id: 5))
        app.ledgerEntryDeleted()
        #expect(app.router.path.isEmpty && app.overlays.toast?.text == "Your ledger entry has been deleted.")
        app.router.push(.uploadReceipt)
        app.submitReceipt(ReceiptUpload(image: UploadImage(jpeg: Data()), note: "", category: "", labels: []))
        #expect(app.router.path.isEmpty && app.overlays.toast?.text == "Uploading receipt... (You can close the app)")
    }
}
